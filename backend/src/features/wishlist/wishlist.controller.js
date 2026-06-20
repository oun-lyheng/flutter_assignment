'use strict';

const wishlistService = require('./wishlist.service');
const catchAsync = require('../../utils/catchAsync');
const AppError = require('../../utils/appError');

exports.getWishlist = catchAsync(async (req, res, next) => {
  const result = await wishlistService.getWishlist(req.user.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.addToWishlist = catchAsync(async (req, res, next) => {
  const { productId } = req.body;

  if (!productId) {
    return next(new AppError('Please provide productId', 400));
  }

  const result = await wishlistService.addToWishlist(req.user.id, productId);
  res.status(201).json({
    status: 'success',
    data: result
  });
});

exports.removeFromWishlist = catchAsync(async (req, res, next) => {
  const productId = req.params.productId;

  if (!productId) {
    return next(new AppError('Please provide productId', 400));
  }

  const result = await wishlistService.removeFromWishlist(req.user.id, productId);
  res.status(200).json({
    status: 'success',
    data: result
  });
});
