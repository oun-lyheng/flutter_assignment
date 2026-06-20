'use strict';

const express = require('express');
const router = express.Router();
const passport = require('passport');
const authController = require('./auth.controller');

// Load passport configuration
require('../../config/passport');

// Google OAuth Web Callback route
router.get('/auth/google/callback', 
  passport.authenticate('google', { failureRedirect: '/login-failed', session: false }),
  authController.googleCallback
);

module.exports = router;
