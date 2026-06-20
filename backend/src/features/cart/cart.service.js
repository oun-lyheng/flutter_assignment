'use strict';

const db = require('../../models');
const AppError = require('../../utils/appError');

/**
 * Get all cart items for a user
 */
exports.getCart = async (userId) => {
  return await db.Cart.findAll({
    where: { userId },
    include: [
      {
        model: db.Product,
        as: 'product',
        attributes: ['id', 'name', 'brand', 'price', 'imageUrl', 'imagePublicId', 'colors', 'sizes', 'description']
      }
    ],
    order: [['createdAt', 'DESC']]
  });
};

/**
 * Add a product to the cart (or increment quantity if already exists)
 */
exports.addToCart = async (userId, productId, quantity, color, size) => {
  // 1. Verify product exists
  const product = await db.Product.findByPk(productId);
  if (!product) {
    throw new AppError('Product not found', 404);
  }

  // 2. Validate color choice
  const availableColors = product.colors.split(',').map(c => c.trim().toLowerCase());
  if (!availableColors.includes(color.trim().toLowerCase())) {
    throw new AppError(`Invalid color choice. Available colors: ${product.colors}`, 400);
  }

  // 3. Validate size choice
  const availableSizes = product.sizes.split(',').map(s => parseInt(s.replace(/\D/g, ''), 10));
  const requestedSize = parseInt(String(size).replace(/\D/g, ''), 10);
  if (!availableSizes.includes(requestedSize)) {
    throw new AppError(`Invalid size choice. Available sizes: ${product.sizes}`, 400);
  }

  // 4. Check if item already exists in cart with same color and size
  let cartItem = await db.Cart.findOne({
    where: {
      userId,
      productId,
      color,
      size: requestedSize
    }
  });

  const qty = quantity ? parseInt(quantity, 10) : 1;

  if (cartItem) {
    // Increment quantity
    cartItem.quantity += qty;
    await cartItem.save();
  } else {
    // Create new cart item
    cartItem = await db.Cart.create({
      userId,
      productId,
      quantity: qty,
      color,
      size: requestedSize
    });
  }

  // Eager load product for response
  return await db.Cart.findByPk(cartItem.id, {
    include: [
      {
        model: db.Product,
        as: 'product',
        attributes: ['id', 'name', 'brand', 'price', 'imageUrl', 'imagePublicId']
      }
    ]
  });
};

/**
 * Update the quantity of a cart item
 */
exports.updateQuantity = async (userId, cartItemId, quantity) => {
  const cartItem = await db.Cart.findOne({
    where: { id: cartItemId, userId }
  });

  if (!cartItem) {
    throw new AppError('Cart item not found', 404);
  }

  const qty = parseInt(quantity, 10);
  if (qty < 1) {
    throw new AppError('Quantity must be at least 1', 400);
  }

  cartItem.quantity = qty;
  await cartItem.save();

  return await db.Cart.findByPk(cartItem.id, {
    include: [
      {
        model: db.Product,
        as: 'product',
        attributes: ['id', 'name', 'brand', 'price', 'imageUrl', 'imagePublicId']
      }
    ]
  });
};

/**
 * Remove an item from the cart
 */
exports.removeFromCart = async (userId, cartItemId) => {
  const cartItem = await db.Cart.findOne({
    where: { id: cartItemId, userId }
  });

  if (!cartItem) {
    throw new AppError('Cart item not found', 404);
  }

  await cartItem.destroy();
  return { message: 'Item removed from cart' };
};
