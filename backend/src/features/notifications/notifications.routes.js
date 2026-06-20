'use strict';

const express = require('express');
const router = express.Router();
const notificationsController = require('./notifications.controller');
const { protect } = require('../auth/auth.middleware');

// Protect all routes
router.use(protect);

router.get('/', notificationsController.getNotifications);
router.post('/test', notificationsController.createTestNotification);

module.exports = router;
