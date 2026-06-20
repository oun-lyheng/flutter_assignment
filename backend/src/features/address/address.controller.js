'use strict';

const addressService = require('./address.service');
const catchAsync = require('../../utils/catchAsync');

exports.getAddresses = catchAsync(async (req, res, next) => {
  const result = await addressService.getAddresses(req.user.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.createAddress = catchAsync(async (req, res, next) => {
  const result = await addressService.createAddress(req.user.id, req.body);
  res.status(201).json({
    status: 'success',
    data: result
  });
});

exports.deleteAddress = catchAsync(async (req, res, next) => {
  const result = await addressService.deleteAddress(req.user.id, req.params.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.setDefaultAddress = catchAsync(async (req, res, next) => {
  const result = await addressService.setDefaultAddress(req.user.id, req.params.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});
