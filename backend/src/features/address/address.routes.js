'use strict';

const express = require('express');
const router = express.Router();
const addressController = require('./address.controller');
const { protect } = require('../auth/auth.middleware');

// Protect all routes
router.use(protect);

router.route('/')
  .get(addressController.getAddresses)
  .post(addressController.createAddress);

router.route('/:id')
  .delete(addressController.deleteAddress);

router.route('/:id/default')
  .patch(addressController.setDefaultAddress);

module.exports = router;
