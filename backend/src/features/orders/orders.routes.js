'use strict';

const express = require('express');
const router = express.Router();
const ordersController = require('./orders.controller');
const { protect } = require('../auth/auth.middleware');

// Protect all endpoints
router.use(protect);

router.post('/checkout', ordersController.checkout);
router.get('/', ordersController.getOrders);
router.get('/:id', ordersController.getOrderById);
router.post('/:id/pay', ordersController.payOrder);

module.exports = router;
