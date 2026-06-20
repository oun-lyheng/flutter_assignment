'use strict';

const authService = require('./auth.service');
const catchAsync = require('../../utils/catchAsync');
const AppError = require('../../utils/appError');

exports.register = catchAsync(async (req, res, next) => {
  const { name, email, password } = req.body;
  if (!name || !email || !password) {
    return next(new AppError('Please provide name, email and password', 400));
  }

  const result = await authService.register(name, email, password);
  res.status(201).json({
    status: 'success',
    data: result
  });
});

exports.verifyOtp = catchAsync(async (req, res, next) => {
  const { email, code } = req.body;
  if (!email || !code) {
    return next(new AppError('Please provide email and verification code', 400));
  }

  const result = await authService.verifyOtp(email, code);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.login = catchAsync(async (req, res, next) => {
  const { email, password } = req.body;
  if (!email || !password) {
    return next(new AppError('Please provide email and password', 400));
  }

  const result = await authService.login(email, password);
  
  if (result.requiresVerification) {
    return res.status(200).json({
      status: 'success',
      requiresVerification: true,
      data: result
    });
  }

  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.googleLogin = catchAsync(async (req, res, next) => {
  const { idToken } = req.body;
  if (!idToken) {
    return next(new AppError('Please provide a Google ID token', 400));
  }

  const result = await authService.googleLogin(idToken);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.refreshToken = catchAsync(async (req, res, next) => {
  const { refreshToken } = req.body;
  const result = await authService.refreshToken(refreshToken);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.forgotPassword = catchAsync(async (req, res, next) => {
  const { email } = req.body;
  if (!email) {
    return next(new AppError('Please provide an email address', 400));
  }

  const result = await authService.forgotPassword(email);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.verifyResetOtp = catchAsync(async (req, res, next) => {
  const { email, code } = req.body;
  if (!email || !code) {
    return next(new AppError('Please provide email and code', 400));
  }

  const result = await authService.verifyResetOtp(email, code);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.resetPassword = catchAsync(async (req, res, next) => {
  const { email, code, newPassword } = req.body;
  if (!email || !code || !newPassword) {
    return next(new AppError('Please provide email, code, and newPassword', 400));
  }

  const result = await authService.resetPassword(email, code, newPassword);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.changePassword = catchAsync(async (req, res, next) => {
  const { currentPassword, newPassword } = req.body;
  if (!currentPassword || !newPassword) {
    return next(new AppError('Please provide currentPassword and newPassword', 400));
  }

  const result = await authService.changePassword(req.user.id, currentPassword, newPassword);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.logout = catchAsync(async (req, res, next) => {
  const { refreshToken } = req.body;
  const result = await authService.logout(refreshToken);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.withdraw = catchAsync(async (req, res, next) => {
  const { reason } = req.body;
  const result = await authService.withdraw(req.user.id, reason);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.googleCallback = catchAsync(async (req, res, next) => {
  const result = await authService.issueSessionForUser(req.user);
  res.status(200).json({
    status: 'success',
    message: 'Google Sign-In successful!',
    data: result
  });
});

exports.getMe = catchAsync(async (req, res, next) => {
  const result = await authService.getProfile(req.user.id);
  res.status(200).json({
    status: 'success',
    data: result
  });
});

exports.updateProfile = catchAsync(async (req, res, next) => {
  const { name, avatarUrl } = req.body;
  const result = await authService.updateProfile(req.user.id, { name, avatarUrl });
  res.status(200).json({
    status: 'success',
    message: 'Profile updated successfully',
    data: result
  });
});


