'use strict';

const express = require('express');
const router = express.Router();
const productsController = require('./products.controller');
const { protect, restrictTo } = require('../auth/auth.middleware');

// Public Product Catalog routes
router.get('/products', productsController.getProducts);
router.get('/categories', productsController.getCategories);
router.get('/products/:id', productsController.getProductById);

// Protected Admin Product Management routes
router.post('/products', protect, restrictTo('admin'), productsController.createProduct);
router.put('/products/:id', protect, restrictTo('admin'), productsController.updateProduct);
router.delete('/products/:id', protect, restrictTo('admin'), productsController.deleteProduct);
router.post('/categories', protect, restrictTo('admin'), productsController.createCategory);
router.put('/categories/:id', protect, restrictTo('admin'), productsController.updateCategory);
router.delete('/categories/:id', protect, restrictTo('admin'), productsController.deleteCategory);
router.post('/products/:id/gallery', protect, restrictTo('admin'), productsController.addProductImage);

module.exports = router;
