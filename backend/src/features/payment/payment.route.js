'use strict';

const express = require('express');
const router = express.Router();
const paymentController = require('./payment.controller');
const { protect } = require('../auth/auth.middleware');

// Initiate checkout — returns ABA PayWay purchase form fields
router.post('/initiate', protect, paymentController.initiatePayment);

// Check ABA PayWay transaction status (check-transaction-2)
router.post('/check-transaction', protect, paymentController.checkTransaction);

// Render hosted checkout page (WebView loads this, auto-submits form to ABA /purchase)
router.get('/checkout-page/:orderId', protect, paymentController.checkoutPage);

// ABA PayWay return URL redirects
router.all('/success', paymentController.successPage);
router.all('/cancel',  paymentController.cancelPage);

// Sandbox-only: simulate a webhook payment confirmation
router.post('/simulate-webhook', protect, paymentController.simulateWebhook);

// ABA PayWay server-to-server webhook (public — ABA calls this)
router.post('/webhook', paymentController.handleWebhook);

module.exports = router;
