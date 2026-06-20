'use strict';

const notificationsService = require('./notifications.service');
const catchAsync = require('../../utils/catchAsync');

exports.getNotifications = catchAsync(async (req, res, next) => {
  const result = await notificationsService.getNotifications(req.user.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.createTestNotification = catchAsync(async (req, res, next) => {
  const result = await notificationsService.createNotification(
    req.user.id,
    'Push Notifications Enabled',
    'Verify completed! You will now receive alerts for orders and payments.',
    'paid',
    '#4CAF50'
  );
  res.status(201).json({
    status: 'success',
    data: result
  });
});
