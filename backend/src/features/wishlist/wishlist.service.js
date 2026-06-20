'use strict';

const db = require('../../models');
const AppError = require('../../utils/appError');

/**
 * Get all wishlist items for a user
 */
exports.getWishlist = async (userId) => {
  return await db.Wishlist.findAll({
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
 * Add a product to the user's wishlist
 */
exports.addToWishlist = async (userId, productId) => {
  // 1. Verify product exists
  const product = await db.Product.findByPk(productId);
  if (!product) {
    throw new AppError('Product not found', 404);
  }

  // 2. Check if already favorited
  let wishlistItem = await db.Wishlist.findOne({
    where: { userId, productId }
  });

  if (!wishlistItem) {
    wishlistItem = await db.Wishlist.create({
      userId,
      productId
    });
  }

  // Eager load product for response
  return await db.Wishlist.findByPk(wishlistItem.id, {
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
 * Remove a product from the user's wishlist by product ID
 */
exports.removeFromWishlist = async (userId, productId) => {
  const wishlistItem = await db.Wishlist.findOne({
    where: { userId, productId }
  });

  if (!wishlistItem) {
    throw new AppError('Wishlist item not found', 404);
  }

  await wishlistItem.destroy();
  return { message: 'Product removed from wishlist' };
};
