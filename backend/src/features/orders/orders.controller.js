'use strict';

const ordersService = require('./orders.service');
const catchAsync = require('../../utils/catchAsync');
const AppError = require('../../utils/appError');

exports.checkout = catchAsync(async (req, res, next) => {
  const result = await ordersService.checkout(req.user.id);
  res.status(201).json({
    status: 'success',
    data: result
  });
});

exports.getOrders = catchAsync(async (req, res, next) => {
  const result = await ordersService.getOrders(req.user.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.getOrderById = catchAsync(async (req, res, next) => {
  const result = await ordersService.getOrderById(req.user.id, req.params.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.payOrder = catchAsync(async (req, res, next) => {
  const { paymentMethod, transactionId, apipaywayRef, rawResponse } = req.body;
  const orderId = req.params.id;

  if (!transactionId) {
    return next(new AppError('Please provide a transactionId for payment confirmation', 400));
  }

  const result = await ordersService.payOrder(
    req.user.id,
    orderId,
    paymentMethod,
    transactionId,
    apipaywayRef,
    rawResponse
  );

  res.status(200).json({
    status: 'success',
    message: 'Payment confirmed and order completed!',
    data: result
  });
});
