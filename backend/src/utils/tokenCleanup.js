'use strict';

const cron = require('node-cron');
const db = require('../models');
const { Op } = require('sequelize');

/**
 * Deletes all expired refresh tokens from the database.
 */
const cleanExpiredTokens = async () => {
  try {
    const deletedCount = await db.RefreshToken.destroy({
      where: {
        expireAt: {
          [Op.lt]: new Date()
        }
      }
    });
    if (deletedCount > 0) {
      console.log(`🧹 [Cron Cleanup] Deleted ${deletedCount} expired refresh tokens from the database.`);
    }
  } catch (error) {
    console.error('❌ [Cron Cleanup Error] Failed to delete expired refresh tokens:', error.message);
  }
};

module.exports = () => {
  // Run once immediately on server startup to clean any expired tokens
  cleanExpiredTokens();

  // Schedule to run every day at midnight (00:00) using node-cron
  cron.schedule('0 0 * * *', () => {
    console.log('⏰ [Cron Cleanup] Running scheduled daily expired token cleanup...');
    cleanExpiredTokens();
  });
};
