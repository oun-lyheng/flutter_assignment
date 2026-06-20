'use strict';

const catchAsync = require('../../utils/catchAsync');
const AppError = require('../../utils/appError');
const { uploadBufferImageToCloudinary } = require('../../utils/uploadImage');

exports.uploadProfileImage = catchAsync(async (req, res, next) => {
  if (!req.file) {
    return next(new AppError('No file uploaded or file format is invalid', 400));
  }

  // Upload memory buffer directly to Cloudinary
  const result = await uploadBufferImageToCloudinary(req.file.buffer, {
    folder: 'nike_shop/profile'
  });

  res.status(200).json({
    status: 'success',
    message: 'Profile image uploaded successfully',
    data: {
      url: result.secure_url,
      filename: result.public_id,
      mimetype: req.file.mimetype,
      size: req.file.size
    }
  });
});

exports.uploadProductImage = catchAsync(async (req, res, next) => {
  if (!req.file) {
    return next(new AppError('No file uploaded or file format is invalid', 400));
  }

  // Upload memory buffer directly to Cloudinary
  const result = await uploadBufferImageToCloudinary(req.file.buffer, {
    folder: 'nike_shop/product'
  });

  res.status(200).json({
    status: 'success',
    message: 'Product image uploaded successfully',
    data: {
      url: result.secure_url,
      filename: result.public_id,
      mimetype: req.file.mimetype,
      size: req.file.size
    }
  });
});

exports.uploadCategoryImage = catchAsync(async (req, res, next) => {
  if (!req.file) {
    return next(new AppError('No file uploaded or file format is invalid', 400));
  }

  // Upload memory buffer directly to Cloudinary
  const result = await uploadBufferImageToCloudinary(req.file.buffer, {
    folder: 'nike_shop/category'
  });

  res.status(200).json({
    status: 'success',
    message: 'Category image uploaded successfully',
    data: {
      url: result.secure_url,
      filename: result.public_id,
      mimetype: req.file.mimetype,
      size: req.file.size
    }
  });
});
