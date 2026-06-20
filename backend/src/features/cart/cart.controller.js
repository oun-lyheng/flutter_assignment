'use strict';

const cartService = require('./cart.service');
const catchAsync = require('../../utils/catchAsync');
const AppError = require('../../utils/appError');

exports.getCart = catchAsync(async (req, res, next) => {
  const result = await cartService.getCart(req.user.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.addToCart = catchAsync(async (req, res, next) => {
  const { productId, quantity, color, size } = req.body;

  if (!productId || !color || size === undefined) {
    return next(new AppError('Please provide productId, color, and size', 400));
  }

  const result = await cartService.addToCart(req.user.id, productId, quantity, color, size);
  res.status(201).json({
    status: 'success',
    data: result
  });
});

exports.updateQuantity = catchAsync(async (req, res, next) => {
  const { quantity } = req.body;
  const cartItemId = req.params.id;

  if (quantity === undefined) {
    return next(new AppError('Please provide quantity', 400));
  }

  const result = await cartService.updateQuantity(req.user.id, cartItemId, quantity);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.removeFromCart = catchAsync(async (req, res, next) => {
  const cartItemId = req.params.id;
  const result = await cartService.removeFromCart(req.user.id, cartItemId);
  res.status(200).json({
    status: 'success',
    data: result
  });
});
