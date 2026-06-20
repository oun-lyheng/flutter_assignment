'use strict';

const express = require('express');
const router = express.Router();
const passport = require('passport');
const authController = require('./auth.controller');
const { protect } = require('./auth.middleware');

// Load passport configuration
require('../../config/passport');

router.post('/register', authController.register);
router.post('/verify-otp', authController.verifyOtp);
router.post('/login', authController.login);
router.post('/google', authController.googleLogin); // Handheld client POST flow

// Browser Redirect Google OAuth flow
router.get('/google', passport.authenticate('google', { scope: ['profile', 'email'], session: false }));

router.post('/refresh', authController.refreshToken);
router.post('/forgot-password', authController.forgotPassword);
router.post('/verify-reset-otp', authController.verifyResetOtp);
router.post('/reset-password', authController.resetPassword);
router.post('/logout', authController.logout);

// Protected routes
router.use(protect);
router.get('/me', authController.getMe);
router.patch('/profile', authController.updateProfile);
router.patch('/change-password', authController.changePassword);
router.delete('/withdraw', authController.withdraw);

module.exports = router;
