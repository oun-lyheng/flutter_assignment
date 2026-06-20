'use strict';

const paymentService = require('./payment.service');
const catchAsync = require('../../utils/catchAsync');
const AppError = require('../../utils/appError');
const crypto = require('crypto');
const db = require('../../models');
const { getReqTime, buildPurchaseHash, encodeBase64 } = require('../../utils/payment.util');
const notificationsService = require('../notifications/notifications.service');

/**
 * Initiate checkout — returns ABA PayWay purchase form fields.
 * The frontend renders these into an HTML form and POSTs to ABA's /purchase endpoint.
 */
exports.initiatePayment = catchAsync(async (req, res, next) => {
  const { orderId } = req.body;

  if (!orderId) {
    return next(new AppError('Please provide an orderId', 400));
  }

  const result = await paymentService.initiatePayment(req.user.id, orderId.toString());

  res.status(200).json({
    status: 'success',
    data: result
  });
});

/**
 * Check ABA PayWay transaction status via check-transaction-2.
 * Called by the mobile app to poll payment confirmation.
 */
exports.checkTransaction = catchAsync(async (req, res, next) => {
  const { tran_id } = req.body;

  if (!tran_id) {
    return next(new AppError('Please provide a tran_id', 400));
  }

  const result = await paymentService.checkTransaction(req.user.id, tran_id);

  res.status(200).json({
    status: 'success',
    data: result
  });
});

/**
 * Handle ABA PayWay webhook response (server-to-server, public)
 */
exports.handleWebhook = catchAsync(async (req, res, next) => {
  const result = await paymentService.handleWebhook(req.body);

  res.status(200).json({
    status: 'success',
    message: 'Webhook processed successfully',
    data: result
  });
});

/**
 * Simulate Webhook callback from the app (Sandbox testing only)
 */
exports.simulateWebhook = catchAsync(async (req, res, next) => {
  const { tran_id, status = '0' } = req.body;
  if (!tran_id) {
    return next(new AppError('Please provide a tran_id', 400));
  }

  const payment = await db.Payment.findOne({ where: { transaction_Id: tran_id } });
  if (!payment) {
    return next(new AppError('Payment transaction not found', 404));
  }

  // Generate Cambodian timestamp
  const datetime = new Intl.DateTimeFormat('en-US', {
    timeZone: 'Asia/Phnom_Penh',
    year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', second: '2-digit',
    hour12: false
  }).format(new Date()).replace(/(\d+)\/(\d+)\/(\d+),?/, '$3-$1-$2');

  const payload = {
    tran_id,
    status:         status.toString(),
    apv:            '123456',
    apipayway_ref:  `PAYWAY${Math.floor(100000000 + Math.random() * 900000000)}`,
    amount:         parseFloat(payment.amount).toFixed(2),
    datetime,
    payment_type:   'abapay'
  };

  // Build valid HMAC-SHA512 signature
  const keys = Object.keys(payload).sort();
  let concatString = '';
  for (const k of keys) concatString += payload[k].toString();

  const hash = crypto
    .createHmac('sha512', process.env.ABA_PAYWAY_API_KEY)
    .update(concatString)
    .digest('base64');

  payload.hash = hash;

  const result = await paymentService.handleWebhook(payload);

  res.status(200).json({
    status: 'success',
    message: 'Simulated webhook processed successfully',
    data: result
  });
});

/**
 * Render the ABA PayWay checkout HTML page.
 * Auto-submits a form to ABA's /purchase endpoint.
 * Used by the mobile WebView to load ABA's hosted checkout UI.
 */
exports.checkoutPage = catchAsync(async (req, res, next) => {
  const { orderId } = req.params;
  const userId = req.user.id;

  const order = await db.Order.findOne({
    where: { id: orderId, userId },
    include: [
      { model: db.OrderItem, as: 'items' },
      { model: db.Payment,   as: 'payment' }
    ]
  });

  if (!order)                                             return next(new AppError('Order not found', 404));
  if (order.status === 'Completed' || order.status === 'Paid')
    return res.send('<h2>This order has already been paid.</h2>');

  const user = await db.User.findByPk(userId);
  if (!user) return next(new AppError('User not found', 404));

  const nameParts = user.name.trim().split(/\s+/);
  const firstname = nameParts[0] || 'Guest';
  const lastname  = nameParts.slice(1).join(' ') || 'User';

  const itemsArray  = order.items.map(item => ({
    name:     item.name,
    quantity: item.quantity.toString(),
    price:    parseFloat(item.price).toFixed(2)
  }));
  const itemsBase64 = encodeBase64(JSON.stringify(itemsArray));

  const req_time = getReqTime();
  let tran_id = order.payment?.transaction_Id;
  if (!tran_id) {
    tran_id = `ORD-${order.id}-${Date.now().toString().slice(-8)}`;
  }

  if (order.payment) {
    order.payment.transaction_Id = tran_id;
    order.payment.remark         = 'Checkout page opened';
    await order.payment.save();
  }

  const host           = req.get('host');
  const protocol       = req.protocol;
  const backendBaseUrl = process.env.BACKEND_URL || `${protocol}://${host}`;

  // Only return_url is base64-encoded — matching paymentMine.js exactly
  const encodedReturnUrl = encodeBase64(`${backendBaseUrl}/api/payments/webhook`);

  const payload = {
    merchant_id:          process.env.ABA_PAYWAY_MERCHANT_ID,  // merchant_id first ✓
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
    payment_option:       'abapay',
    return_url:           encodedReturnUrl,                       // base64 ✓
    cancel_url:           `${backendBaseUrl}/api/payments/cancel`,  // plain ✓
    continue_success_url: `${backendBaseUrl}/api/payments/success`, // plain ✓
    currency:             'USD',
    payment_gate:         0,
  };

  const hash = buildPurchaseHash(payload);
  payload.hash = hash;

  const purchaseUrl = `${process.env.ABA_PAYWAY_BASE_URL}/api/payment-gateway/v1/payments/purchase`;
  const sdkUrl = 'https://checkout.payway.com.kh/plugins/checkout2-0.js';

  const html = `
    <!DOCTYPE html>
    <html>
      <head>
        <title>ABA PayWay Checkout</title>
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <style>
          body {
            font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif;
            background: #f7f9fc;
            display: flex; flex-direction: column;
            align-items: center; justify-content: center;
            min-height: 100vh; margin: 0; color: #333;
          }
          .spinner {
            border: 4px solid rgba(0,87,123,0.1);
            width: 48px; height: 48px;
            border-radius: 50%;
            border-left-color: #00577B;
            animation: spin 0.9s linear infinite;
            margin-bottom: 16px;
          }
          @keyframes spin { 0%{transform:rotate(0deg)} 100%{transform:rotate(360deg)} }
          h3 { font-weight: 600; color: #00577B; margin: 0; }
          p  { color: #888; font-size: 13px; margin-top: 8px; }
        </style>
        <!-- ABA PayWay checkout SDK — same script used on web -->
        <script src="${sdkUrl}"></script>
      </head>
      <body>
        <div class="spinner"></div>
        <h3>Opening ABA PayWay...</h3>
        <p>QR code will appear shortly</p>

        <!-- Hidden form — AbaPayway.checkout() reads this, not form.submit() -->
        <form id="aba_merchant_request"
              method="POST"
              action="${purchaseUrl}"
              target="aba_webservice">
          ${Object.entries(payload).map(([k, v]) =>
            `<input type="hidden" name="${k}" value="${v}" />`
          ).join('\n          ')}
        </form>

        <script>
          console.log("Checkout page script starting...");
          window.addEventListener('load', function () {
            console.log("Window load event fired. AbaPayway type: " + typeof AbaPayway);
            if (typeof AbaPayway !== 'undefined') {
              try {
                console.log("Attempting to run AbaPayway.checkout()...");
                AbaPayway.checkout();
                console.log("AbaPayway.checkout() ran.");
              } catch (err) {
                console.error("Javascript Error during checkout call:", err.message || err);
              }
            } else {
              console.warn("AbaPayway is undefined. Trying timeout fallback...");
              setTimeout(function () {
                console.log("Timeout fired. AbaPayway type: " + typeof AbaPayway);
                if (typeof AbaPayway !== 'undefined') {
                  try {
                    console.log("Attempting to run AbaPayway.checkout() in timeout...");
                    AbaPayway.checkout();
                    console.log("AbaPayway.checkout() ran in timeout.");
                  } catch (err) {
                    console.error("Javascript Error during checkout call in timeout:", err.message || err);
                  }
                } else {
                  console.error("AbaPayway SDK script failed to load. AbaPayway is still undefined.");
                }
              }, 1500);
            }
          });
        </script>
      </body>
    </html>
  `;

  res.status(200).send(html);
});

/**
 * Payment success redirect page.
 * ABA PayWay calls continue_success_url with query params including tran_id after payment.
 * We use this to auto-confirm the payment in the DB immediately.
 */
exports.successPage = catchAsync(async (req, res) => {
  // ABA sends tran_id in either query or body
  const tran_id = req.query.tran_id || req.body?.tran_id;

  if (tran_id) {
    try {
      // Try to find and confirm the payment directly
      const payment = await db.Payment.findOne({
        where: { transaction_Id: tran_id },
        include: [{ model: db.Order, as: 'order' }]
      });

      if (payment && payment.order && payment.status !== 'Paid') {
        const order = payment.order;
        await db.sequelize.transaction(async (t) => {
          payment.status        = 'Paid';
          payment.paymentMethod = 'ABA PayWay';
          payment.remark        = 'Confirmed via continue_success_url redirect';
          payment.paidAt        = new Date();
          await payment.save({ transaction: t });

          order.status = 'Completed';
          await order.save({ transaction: t });

          await db.Cart.destroy({ where: { userId: order.userId }, transaction: t });

          await notificationsService.createNotification(
            order.userId,
            'Payment Successful',
            `Thank you! Payment of $${parseFloat(order.total).toFixed(2)} for Order #${order.id} was confirmed.`,
            'payment',
            '#2E7D32'
          );
        });
        console.log(`[successPage] Auto-confirmed payment for tran_id=${tran_id}`);
      }
    } catch (err) {
      console.error('[successPage] Error auto-confirming payment:', err.message);
    }
  }

  const html = `
    <!DOCTYPE html><html>
    <head><title>Payment Success</title><meta name="viewport" content="width=device-width,initial-scale=1">
    <style>
      body{font-family:sans-serif;background:#e8f5e9;color:#2e7d32;display:flex;flex-direction:column;
           align-items:center;justify-content:center;height:100vh;margin:0;text-align:center;padding:20px}
      .icon{font-size:64px;margin-bottom:20px}
      h2{font-weight:800;font-size:24px;margin:0 0 10px}
      p{font-size:16px;color:#4caf50;margin:0}
    </style></head>
    <body>
      <div class="icon">✅</div>
      <h2>Payment Successful!</h2>
      <p>Your transaction has been processed. You can close this window.</p>
    </body></html>
  `;
  res.status(200).send(html);
});


/**
 * Payment cancel redirect page
 */
exports.cancelPage = catchAsync(async (req, res) => {
  const html = `
    <!DOCTYPE html><html>
    <head><title>Payment Cancelled</title><meta name="viewport" content="width=device-width,initial-scale=1">
    <style>
      body{font-family:sans-serif;background:#ffebee;color:#c62828;display:flex;flex-direction:column;
           align-items:center;justify-content:center;height:100vh;margin:0;text-align:center;padding:20px}
      .icon{font-size:64px;margin-bottom:20px}
      h2{font-weight:800;font-size:24px;margin:0 0 10px}
      p{font-size:16px;color:#ef5350;margin:0}
    </style></head>
    <body>
      <div class="icon">❌</div>
      <h2>Payment Cancelled</h2>
      <p>You cancelled the transaction. You can close this window.</p>
    </body></html>
  `;
  res.status(200).send(html);
});
