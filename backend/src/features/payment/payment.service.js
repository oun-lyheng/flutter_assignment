'use strict';

const db = require('../../models');
const AppError = require('../../utils/appError');
const notificationsService = require('../notifications/notifications.service');
const crypto = require('crypto');
const { getReqTime, buildPurchaseHash, buildCheckTransactionHash, encodeBase64 } = require('../../utils/payment.util');
const { buildOrderPaidMessage } = require('../../utils/orderDetailTemplate');

/**
 * Build the ABA PayWay purchase form payload + hash.
 * Returns the form fields the frontend must POST to ABA's purchase endpoint.
 * Matches the pattern from paymentMine.js (no direct ABA API call here).
 */
exports.initiatePayment = async (userId, orderId, options = {}) => {
  const order = await db.Order.findOne({
    where: { id: orderId, userId },
    include: [
      { model: db.OrderItem, as: 'items' },
      { model: db.Payment,   as: 'payment' }
    ]
  });

  if (!order) throw new AppError('Order not found', 404);
  if (order.status === 'Completed' || order.status === 'Paid') {
    throw new AppError('This order has already been paid', 400);
  }

  const user = await db.User.findByPk(userId);
  if (!user) throw new AppError('User not found', 404);

  const nameParts = user.name.trim().split(/\s+/);
  const firstname = nameParts[0] || 'Guest';
  const lastname  = nameParts.slice(1).join(' ') || 'User';

  const itemsArray = order.items.map(item => ({
    name:     item.name,
    quantity: item.quantity.toString(),
    price:    parseFloat(item.price).toFixed(2)
  }));
  const itemsBase64 = encodeBase64(JSON.stringify(itemsArray));

  const req_time    = getReqTime();
  const tran_id     = `ORD-${order.id}-${Date.now().toString().slice(-8)}`;
  const purchaseUrl = `${process.env.ABA_PAYWAY_BASE_URL}/api/payment-gateway/v1/payments/purchase`;
  const backendBase = process.env.BACKEND_URL || 'http://localhost:3000';

  // Only return_url is base64-encoded — matching paymentMine.js exactly
  const encodedReturnUrl = encodeBase64(`${backendBase}/api/payments/webhook`);

  const paymentPayload = {
    merchant_id:          process.env.ABA_PAYWAY_MERCHANT_ID,
    req_time,
    tran_id,
    amount:               parseFloat(order.total).toFixed(2),
    items:                itemsBase64,
    shipping:             '0.00',
    firstname,
    lastname,
    email:                user.email || 'user@gmail.com',
    phone:                user.phone || '000000000',
    type:                 'purchase',
    view_type:            'popup',
    payment_option:       'abapay_khqr',
    return_url:           encodedReturnUrl,
    cancel_url:           `${backendBase}/api/payments/cancel`,
    continue_success_url: `${backendBase}/api/payments/success`,
    currency:             'USD',
    payment_gate:         0,
  };

  const hash = buildPurchaseHash(paymentPayload);

  // ── Always ensure a Payment row exists with the tran_id ──────────────────
  // order.payment is null for new orders that haven't had a payment initiated yet
  if (order.payment) {
    // Update existing payment row
    order.payment.transaction_Id = tran_id;
    order.payment.paymentMethod  = 'ABA PayWay';
    order.payment.remark         = 'Purchase form generated - awaiting payment';
    await order.payment.save();
  } else {
    // Create a new Payment row so check-transaction can find it later
    await db.Payment.create({
      orderId:       order.id,
      status:        'Pending',
      amount:        order.total,
      transaction_Id: tran_id,
      paymentMethod: 'ABA PayWay',
      remark:        'Purchase form generated - awaiting payment',
    });
  }

  // SDK URL is hosted on the production domain for both sandbox and production
  const sdkUrl = 'https://checkout.payway.com.kh/plugins/checkout2-0.js';

  return {
    tran_id,
    amount:    paymentPayload.amount,
    action:    purchaseUrl,
    sdkUrl,
    method:    'POST',
    target:    'aba_webservice',
    id:        'aba_merchant_request',
    fields:    { ...paymentPayload, hash }
  };
};


/**
 * Check transaction status via ABA PayWay check-transaction-2 API.
 * Matches createCheckoutTransaction in paymentMine.js.
 */
exports.checkTransaction = async (userId, tranId) => {
  const payment = await db.Payment.findOne({
    where: { transaction_Id: tranId },
    include: [{ model: db.Order, as: 'order' }]
  });

  if (!payment) throw new AppError(`Payment not found for tran_id: ${tranId}`, 404);

  const order = payment.order;
  if (!order) throw new AppError('Associated order not found', 404);

  // Verify order belongs to the requesting user
  if (order.userId !== userId) throw new AppError('Not authorized', 403);

  // If already paid in DB, no need to call ABA again
  if (payment.status === 'Paid' || order.status === 'Completed') {
    const updatedOrder = await db.Order.findByPk(order.id, {
      include: [
        { model: db.OrderItem, as: 'items' },
        { model: db.Payment,   as: 'payment' }
      ]
    });
    return { order: updatedOrder, aba: null, paid: true, paymentStatus: 'APPROVED' };
  }

  const req_time   = getReqTime();
  const merchant_id = process.env.ABA_PAYWAY_MERCHANT_ID;
  const hash        = buildCheckTransactionHash({ req_time, merchant_id, tran_id: tranId });

  const payload = { req_time, merchant_id, tran_id: tranId, hash };

  console.log(`[checkTransaction] Calling ABA check-transaction-2 for tran_id=${tranId}`);

  const response = await fetch(
    `${process.env.ABA_PAYWAY_BASE_URL}/api/payment-gateway/v1/payments/check-transaction-2`,
    {
      method:  'POST',
      headers: { 'Content-Type': 'application/json' },
      body:    JSON.stringify(payload)
    }
  );

  const abaData = await response.json();
  console.log('[checkTransaction] ABA response:', JSON.stringify(abaData));

  // Normalize: ABA sometimes returns code as integer 0 or string '00' or '0'
  const statusCode        = String(abaData?.status?.code ?? '');
  const paymentStatusCode = String(abaData?.data?.payment_status_code ?? '');
  const paymentStatus     = abaData?.data?.payment_status ?? '';

  // Valid API response: code '0', '00' means OK
  const apiOk = statusCode === '00' || statusCode === '0';
  // Payment approved: status_code '00' or '0' AND status string 'APPROVED' or 'PAID'
  const isApproved = apiOk &&
    (paymentStatusCode === '00' || paymentStatusCode === '0') &&
    (paymentStatus === 'APPROVED' || paymentStatus === 'PAID');

  if (isApproved) {
    // ── Payment confirmed ──────────────────────────────────────────────
    await db.sequelize.transaction(async (t) => {
      payment.status        = 'Paid';
      payment.paymentMethod = 'ABA PayWay';
      payment.remark        = `Paid via check-transaction-2 (${abaData?.data?.apipayway_ref || ''})`;
      payment.paidAt        = abaData?.data?.transaction_date
        ? new Date(abaData.data.transaction_date)
        : new Date();
      await payment.save({ transaction: t });

      order.status = 'Completed';
      await order.save({ transaction: t });

      // Expire all other duplicate pending orders for this user
      await db.Order.update(
        { status: 'Expired' },
        {
          where: {
            userId: order.userId,
            status: 'Pending',
            id: { [db.Sequelize.Op.ne]: order.id }
          },
          transaction: t
        }
      );



      // Clear user cart
      await db.Cart.destroy({ where: { userId: order.userId }, transaction: t });

      // In-app notification
      await notificationsService.createNotification(
        order.userId,
        'Payment Successful',
        `Thank you! Payment of $${parseFloat(order.total).toFixed(2)} for Order #${order.id} was confirmed.`,
        'payment',
        '#2E7D32'
      );

      // Telegram alert
      const user       = await db.User.findByPk(order.userId, { transaction: t });
      const orderItems = await db.OrderItem.findAll({ where: { orderId: order.id }, transaction: t });
      const msg        = buildOrderPaidMessage({ order, user, orderItems, paymentMethod: 'ABA PayWay (QR)' });

      t.afterCommit(async () => {
        try {
          await fetch(
            `https://api.telegram.org/bot${process.env.TELEGRAM_BOT_TOKEN}/sendMessage`,
            {
              method:  'POST',
              headers: { 'Content-Type': 'application/json' },
              body:    JSON.stringify({ chat_id: process.env.TELEGRAM_CHAT_ID, text: msg, parse_mode: 'Markdown' })
            }
          );
        } catch (err) {
          console.error('Telegram notification failed:', err.message);
        }
      });
    });
  } else if (apiOk && (paymentStatus === 'FAILED' || paymentStatus === 'DECLINED')) {
    payment.status = `Failed (${paymentStatus})`;
    payment.remark = JSON.stringify(abaData);
    await payment.save();
  }

  const updatedOrder = await db.Order.findByPk(order.id, {
    include: [
      { model: db.OrderItem, as: 'items' },
      { model: db.Payment,   as: 'payment' }
    ]
  });

  return {
    order:       updatedOrder,
    aba:         abaData,
    paid:        payment.status === 'Paid',
    paymentStatus
  };
};

/**
 * Handle ABA PayWay webhook (server-to-server callback).
 */
exports.handleWebhook = async (payload) => {
  const { tran_id, status, apv, apipayway_ref, amount, datetime } = payload;
  const receivedHash = payload.hash;

  if (!tran_id || status === undefined) {
    throw new AppError('Invalid webhook payload structure', 400);
  }

  // Verify webhook signature
  const keys = Object.keys(payload).filter(k => k !== 'hash').sort();
  let concatString = '';
  for (const k of keys) {
    const val = payload[k];
    if (typeof val === 'object' && val !== null) {
      concatString += JSON.stringify(val);
    } else if (val !== undefined && val !== null) {
      concatString += val.toString();
    }
  }

  const generatedHash = crypto
    .createHmac('sha512', process.env.ABA_PAYWAY_API_KEY)
    .update(concatString)
    .digest('base64');

  if (generatedHash !== receivedHash) {
    throw new AppError('Signature verification failed', 400);
  }

  return await db.sequelize.transaction(async (t) => {
    let payment = await db.Payment.findOne({
      where:   { transaction_Id: tran_id },
      include: [{ model: db.Order, as: 'order' }],
      transaction: t
    });

    // Fallback: search by orderId extracted from tran_id
    if (!payment) {
      const match   = tran_id.match(/(?:ORD|txn|qr)[_-](\d+)/);
      const orderId = match ? parseInt(match[1]) : parseInt(tran_id);
      if (!isNaN(orderId)) {
        payment = await db.Payment.findOne({
          where:   { orderId },
          include: [{ model: db.Order, as: 'order' }],
          transaction: t
        });
      }
    }

    if (!payment) throw new AppError(`No payment record for tran_id ${tran_id}`, 404);

    const order = payment.order;
    if (!order) throw new AppError('Associated order not found', 404);

    if (status.toString() === '0') {
      payment.status        = 'Paid';
      payment.paymentMethod = payload.payment_type || 'ABA PayWay';
      payment.remark        = `Paid via webhook${apipayway_ref ? ` (Ref: ${apipayway_ref}, APV: ${apv || ''})` : ''}`;
      payment.paidAt        = datetime ? new Date(datetime) : new Date();
      order.status          = 'Completed';

      await payment.save({ transaction: t });
      await order.save({ transaction: t });

      // Expire all other duplicate pending orders for this user
      await db.Order.update(
        { status: 'Expired' },
        {
          where: {
            userId: order.userId,
            status: 'Pending',
            id: { [db.Sequelize.Op.ne]: order.id }
          },
          transaction: t
        }
      );



      await db.Cart.destroy({ where: { userId: order.userId }, transaction: t });

      await notificationsService.createNotification(
        order.userId,
        'Payment Successful',
        `Thank you! Payment of $${parseFloat(order.total).toFixed(2)} for Order #${order.id} was confirmed.`,
        'payment',
        '#2E7D32'
      );

      const user       = await db.User.findByPk(order.userId, { transaction: t });
      const orderItems = await db.OrderItem.findAll({ where: { orderId: order.id }, transaction: t });
      const msg        = buildOrderPaidMessage({ order, user, orderItems, paymentMethod: 'ABA PayWay (Webhook)' });

      t.afterCommit(async () => {
        try {
          await fetch(
            `https://api.telegram.org/bot${process.env.TELEGRAM_BOT_TOKEN}/sendMessage`,
            {
              method:  'POST',
              headers: { 'Content-Type': 'application/json' },
              body:    JSON.stringify({ chat_id: process.env.TELEGRAM_CHAT_ID, text: msg, parse_mode: 'Markdown' })
            }
          );
        } catch (err) {
          console.error('Telegram notification failed:', err.message);
        }
      });
    } else {
      payment.status = `Failed (${status})`;
      payment.remark = `Payment failed with status ${status}`;
      await payment.save({ transaction: t });
      await order.save({ transaction: t });
    }

    return await db.Order.findByPk(order.id, {
      include: [
        { model: db.OrderItem, as: 'items' },
        { model: db.Payment,   as: 'payment' }
      ],
      transaction: t
    });
  });
};
