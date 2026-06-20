'use strict';

const express = require('express');
const router = express.Router();
const uploadController = require('./upload.controller');
const { uploadProfile, uploadProduct } = require('./upload.middleware');
const { protect, restrictTo } = require('../auth/auth.middleware');

// Protect all upload routes
router.use(protect);

// User profile image upload
router.post('/profile', uploadProfile.single('image'), uploadController.uploadProfileImage);

// Admin product image upload
router.post('/product', restrictTo('admin'), uploadProduct.single('image'), uploadController.uploadProductImage);

// Admin category image upload
router.post('/category', restrictTo('admin'), uploadProduct.single('image'), uploadController.uploadCategoryImage);

module.exports = router;
