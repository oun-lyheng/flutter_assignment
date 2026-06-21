'use strict';

const db = require('../../models');
const AppError = require('../../utils/appError');
const notificationsService = require('../notifications/notifications.service');

/**
 * Perform checkout for the user's active cart items
 */
exports.checkout = async (userId) => {
  return await db.sequelize.transaction(async (t) => {
    // 1. Get all cart items
    const cartItems = await db.Cart.findAll({
      where: { userId },
      include: [{ model: db.Product, as: 'product' }],
      transaction: t
    });

    if (cartItems.length === 0) {
      throw new AppError('Your cart is empty', 400);
    }

    // 2. Calculate order total
    let total = 0;
    cartItems.forEach((item) => {
      total += parseFloat(item.product.price) * item.quantity;
    });

    // 3. Create the Order
    const order = await db.Order.create({
      userId,
      total,
      status: 'Pending'
    }, { transaction: t });

    // 4. Create Order Items from Cart
    const orderItemsData = cartItems.map((item) => ({
      orderId: order.id,
      productId: item.productId,
      name: item.product.name,
      price: item.product.price,
      quantity: item.quantity,
      color: item.color,
      size: item.size
    }));
    await db.OrderItem.bulkCreate(orderItemsData, { transaction: t });

    // 5. Create default pending Payment record
    const tempTxnId = `pending_txn_${order.id}_${Date.now()}_${Math.random().toString(36).substring(2, 7)}`;
    await db.Payment.create({
      orderId: order.id,
      status: 'Pending',
      amount: total,
      transaction_Id: tempTxnId,
      paymentMethod: 'ABA PayWay',
      remark: 'Pending payment initiation'
    }, { transaction: t });

    // 6. Create notification in background (after commit, so we run outside transaction or inside)
    await notificationsService.createNotification(
      userId,
      'Order Placed Successfully',
      `Your order (ID: #${order.id}) totaling $${total.toFixed(2)} has been placed. Please complete the payment.`,
      'shopping_bag',
      '#E5A93C'
    );

    // 7. Return created order with eager-loaded details
    return await db.Order.findByPk(order.id, {
      include: [
        { model: db.OrderItem, as: 'items', include: [{ model: db.Product, as: 'product', attributes: ['imageUrl'] }] },
        { model: db.Payment, as: 'payment' }
      ],
      transaction: t
    });
  });
};

/**
 * Get all order history for a user
 */
exports.getOrders = async (userId) => {
  // Check for the latest completed order
  const latestCompletedOrder = await db.Order.findOne({
    where: { userId, status: 'Completed' },
    order: [['createdAt', 'DESC']]
  });

  if (latestCompletedOrder) {
    // Retroactively expire any pending orders created before this completed order
    await db.Order.update(
      { status: 'Expired' },
      {
        where: {
          userId,
          status: 'Pending',
          createdAt: { [db.Sequelize.Op.lt]: latestCompletedOrder.createdAt }
        }
      }
    );
  }

  return await db.Order.findAll({
    where: { userId },
    include: [
      { model: db.OrderItem, as: 'items', include: [{ model: db.Product, as: 'product', attributes: ['imageUrl'] }] },
      { model: db.Payment, as: 'payment' }
    ],
    order: [['createdAt', 'DESC']]
  });
};

/**
 * Get single order details
 */
exports.getOrderById = async (userId, orderId) => {
  const order = await db.Order.findOne({
    where: { id: orderId, userId },
    include: [
      { model: db.OrderItem, as: 'items', include: [{ model: db.Product, as: 'product', attributes: ['imageUrl'] }] },
      { model: db.Payment, as: 'payment' }
    ]
  });

  if (!order) {
    throw new AppError('Order not found', 404);
  }

  return order;
};

/**
 * Confirm payment for an order
 */
exports.payOrder = async (userId, orderId, paymentMethod, transactionId, apipaywayRef, rawResponse) => {
  if (!transactionId) {
    throw new AppError('Transaction ID is required to confirm payment', 400);
  }

  return await db.sequelize.transaction(async (t) => {
    const order = await db.Order.findOne({
      where: { id: orderId, userId },
      include: [{ model: db.Payment, as: 'payment' }],
      transaction: t
    });

    if (!order) {
      throw new AppError('Order not found', 404);
    }

    if (order.status === 'Completed' || order.status === 'Paid') {
      throw new AppError('Order has already been paid', 400);
    }

    // Update Order status
    order.status = 'Completed';
    await order.save({ transaction: t });

    // Expire all other duplicate pending orders for this user
    await db.Order.update(
      { status: 'Expired' },
      {
        where: {
          userId,
          status: 'Pending',
          id: { [db.Sequelize.Op.ne]: orderId }
        },
        transaction: t
      }
    );


    // Update Payment status & transaction reference
    const payment = order.payment;
    if (payment) {
      payment.status = 'Paid';
      payment.paymentMethod = paymentMethod || 'ABA PayWay';
      payment.transaction_Id = transactionId;
      payment.remark = 'Paid successfully';
      payment.paidAt = new Date();
      await payment.save({ transaction: t });
    }

    // Empty the user's cart on successful payment completion
    await db.Cart.destroy({
      where: { userId },
      transaction: t
    });

    // Trigger payment notification
    await notificationsService.createNotification(
      userId,
      'Payment Successful',
      `Thank you! Payment of $${parseFloat(order.total).toFixed(2)} for Order #${order.id} was confirmed.`,
      'payment',
      '#2E7D32'
    );

    return await db.Order.findByPk(order.id, {
      include: [
        { model: db.OrderItem, as: 'items', include: [{ model: db.Product, as: 'product', attributes: ['imageUrl'] }] },
        { model: db.Payment, as: 'payment' }
      ],
      transaction: t
    });
  });
};
