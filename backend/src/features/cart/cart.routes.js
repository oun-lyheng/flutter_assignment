'use strict';

const express = require('express');
const router = express.Router();
const cartController = require('./cart.controller');
const { protect } = require('../auth/auth.middleware');

// Secure all endpoints below
router.use(protect);

router.route('/')
  .get(cartController.getCart)
  .post(cartController.addToCart);

router.route('/:id')
  .patch(cartController.updateQuantity)
  .delete(cartController.removeFromCart);

module.exports = router;
