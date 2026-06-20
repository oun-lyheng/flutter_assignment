'use strict';

const db = require('../../models');

const getFormattedTime = () => {
  try {
    return new Intl.DateTimeFormat('en-US', {
      dateStyle: 'medium',
      timeStyle: 'short',
      timeZone: 'Asia/Phnom_Penh'
    }).format(new Date());
  } catch (err) {
    return new Date().toLocaleString();
  }
};

/**
 * Get all notifications for a user
 */
exports.getNotifications = async (userId) => {
  return await db.Notification.findAll({
    where: { userId },
    order: [['createdAt', 'DESC']]
  });
};

/**
 * Create a new notification for a user
 */
exports.createNotification = async (userId, title, message, icon, color) => {
  return await db.Notification.create({
    userId,
    title,
    message,
    time: getFormattedTime(),
    icon,
    color
  });
};
