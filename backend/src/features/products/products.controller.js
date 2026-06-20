'use strict';

const productsService = require('./products.service');
const catchAsync = require('../../utils/catchAsync');

/**
 * Fetch all categories
 */
exports.getCategories = catchAsync(async (req, res, next) => {
  const result = await productsService.getCategories();
  res.status(200).json({
    status: 'success',
    data: result
  });
});

/**
 * Create new category (Admin only)
 */
exports.createCategory = catchAsync(async (req, res, next) => {
  const { name, iconUrl } = req.body;
  const result = await productsService.createCategory(name, iconUrl);
  res.status(201).json({
    status: 'success',
    data: result
  });
});

/**
 * Fetch products list with query filtering, pagination, and sorting
 */
exports.getProducts = catchAsync(async (req, res, next) => {
  const result = await productsService.getProducts(req.query);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

/**
 * Fetch a single product detail with gallery images loaded
 */
exports.getProductById = catchAsync(async (req, res, next) => {
  const result = await productsService.getProductById(req.params.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

/**
 * Create a new product (Admin only)
 */
exports.createProduct = catchAsync(async (req, res, next) => {
  const result = await productsService.createProduct(req.body);
  res.status(201).json({
    status: 'success',
    data: result
  });
});

/**
 * Add a gallery image to a product detail carousel (Admin only)
 */
exports.addProductImage = catchAsync(async (req, res, next) => {
  const { imageUrl, imagePublicId } = req.body;
  const result = await productsService.addProductImage(req.params.id, imageUrl, imagePublicId);
  res.status(201).json({
    status: 'success',
    data: result
  });
});

/**
 * Update a category (Admin only)
 */
exports.updateCategory = catchAsync(async (req, res, next) => {
  const { name, iconUrl } = req.body;
  const result = await productsService.updateCategory(req.params.id, name, iconUrl);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

/**
 * Delete a category (Admin only)
 */
exports.deleteCategory = catchAsync(async (req, res, next) => {
  const result = await productsService.deleteCategory(req.params.id);
  res.status(200).json({
    status: 'success',
    message: result.message
  });
});

/**
 * Update a product (Admin only)
 */
exports.updateProduct = catchAsync(async (req, res, next) => {
  const result = await productsService.updateProduct(req.params.id, req.body);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

/**
 * Delete a product (Admin only)
 */
exports.deleteProduct = catchAsync(async (req, res, next) => {
  const result = await productsService.deleteProduct(req.params.id);
  res.status(200).json({
    status: 'success',
    message: result.message
  });
});
