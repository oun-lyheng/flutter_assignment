'use strict';

const express = require('express');
const router = express.Router();
const wishlistController = require('./wishlist.controller');
const { protect } = require('../auth/auth.middleware');

// Protect all routes
router.use(protect);

router.route('/')
  .get(wishlistController.getWishlist)
  .post(wishlistController.addToWishlist);

router.route('/:productId')
  .delete(wishlistController.removeFromWishlist);

module.exports = router;
