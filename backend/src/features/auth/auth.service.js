'use strict';

const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const db = require('../../models');
const AppError = require('../../utils/appError');
const sendEmail = require('../../utils/email');
const getEmailTemplate = require('../../utils/emailTemplate');
const firebaseAdmin = require('../../config/firebase');

const generateAccessToken = (user) => {
  return jwt.sign(
    { id: user.id, email: user.email, role: user.role },
    process.env.JWT_SECRET,
    { expiresIn: process.env.JWT_EXPIRES_IN || '1d' }
  );
};

const generateRefreshToken = (user) => {
  return jwt.sign(
    { id: user.id },
    process.env.JWT_REFRESH_SECRET,
    { expiresIn: process.env.JWT_REFRESH_EXPIRES_IN || '7d' }
  );
};

const generateOTP = () => {
  // Returns a 4-digit code that does not start with 0
  return Math.floor(1000 + Math.random() * 9000).toString();
};

/**
 * Issue access token and refresh token session for an authenticated user
 */
exports.issueSessionForUser = async (user) => {
  const accessToken = generateAccessToken(user);
  const refreshToken = generateRefreshToken(user);

  const refreshExpiry = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000); // 7 days
  await db.RefreshToken.create({
    token: refreshToken,
    userId: user.id,
    expireAt: refreshExpiry,
    isRevoked: false
  });

  const profile = await db.UserProfile.findOne({ where: { userId: user.id } });

  return {
    user: {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      avatarUrl: profile ? profile.avatarUrl : null
    },
    accessToken,
    refreshToken
  };
};

/**
 * Register a new user manually
 */
exports.register = async (name, email, password) => {
  // 1. Check if user already exists
  const existingUser = await db.User.findOne({ where: { email } });
  if (existingUser) {
    throw new AppError('Email is already registered', 400);
  }

  // 2. Hash password
  const hashedPassword = await bcrypt.hash(password, 12);

  // 3. Create user
  const user = await db.User.create({
    name,
    email,
    password: hashedPassword,
    authProvider: 'local',
    role: 'user',
    isOnline: false
  });

  // 4. Create empty user profile
  await db.UserProfile.create({
    userId: user.id,
    avatarUrl: null,
    avatarPublicId: null
  });

  // Sync to Firebase Authentication if active
  if (firebaseAdmin) {
    try {
      const fbUser = await firebaseAdmin.createUser({
        email,
        password,
        displayName: name,
        emailVerified: false
      });
      user.firebaseUid = fbUser.uid;
      await user.save();
      console.log(`[Firebase Sync] Synced unverified manual user to Firebase Auth: ${email} (UID: ${fbUser.uid})`);
    } catch (fbErr) {
      console.warn(`[Firebase Sync Warning] Could not sync manual user to Firebase Auth at registration:`, fbErr.message);
    }
  }

  // 5. Generate and store OTP
  const otpCode = generateOTP();
  const expireAt = new Date(Date.now() + 15 * 60 * 1000); // 15 mins expiry

  await db.OtpCode.create({
    code: otpCode,
    expireAt,
    isUsed: false,
    userId: user.id
  });

  // For assignment/development purposes, we print the OTP
  console.log(`[OTP Verification] Generated code ${otpCode} for user: ${email}`);

  // Send real email with the verification OTP
  try {
    const htmlMessage = getEmailTemplate(otpCode, name, 'verification');

    await sendEmail({
      email: user.email,
      subject: 'Verify your Nike Account (4-digit OTP)',
      message: `Your verification code is ${otpCode}. It is valid for 15 minutes.`,
      html: htmlMessage
    });
  } catch (err) {
    // Rollback user creation if email sending fails to avoid database clutter
    await db.UserProfile.destroy({ where: { userId: user.id } });
    await db.User.destroy({ where: { id: user.id } });
    console.error('Failed to send registration email:', err);
    throw new AppError('There was an error sending the verification email. Please check your email or try again.', 500);
  }

  return {
    userId: user.id,
    email: user.email,
    message: 'Registration successful! Verification OTP sent.',
    otp: otpCode // Sent back in response for easy school assignment testing
  };
};

/**
 * Verify registration OTP and activate/login user
 */
exports.verifyOtp = async (email, code) => {
  const user = await db.User.findOne({ where: { email } });
  if (!user) {
    throw new AppError('User not found', 404);
  }

  // Find active OTP
  const otp = await db.OtpCode.findOne({
    where: {
      userId: user.id,
      code,
      isUsed: false
    }
  });

  if (!otp) {
    throw new AppError('Invalid verification code', 400);
  }

  if (new Date() > otp.expireAt) {
    throw new AppError('Verification code has expired', 400);
  }

  // Mark OTP as used
  otp.isUsed = true;
  await otp.save();

  // Generate session tokens
  const accessToken = generateAccessToken(user);
  const refreshToken = generateRefreshToken(user);

  // Save refresh token in DB
  const refreshExpiry = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000); // 7 days
  await db.RefreshToken.create({
    token: refreshToken,
    userId: user.id,
    expireAt: refreshExpiry,
    isRevoked: false
  });

  // Fetch full profile info
  const profile = await db.UserProfile.findOne({ where: { userId: user.id } });

  // Sync verification status to Firebase Auth
  if (firebaseAdmin) {
    try {
      let firebaseUid = user.firebaseUid;
      let fbUser;
      
      if (firebaseUid) {
        fbUser = await firebaseAdmin.updateUser(firebaseUid, { emailVerified: true });
        console.log(`[Firebase Sync] Updated emailVerified status to true for: ${email}`);
      } else {
        // Fallback: look up by email if firebaseUid is not stored yet
        try {
          fbUser = await firebaseAdmin.getUserByEmail(email);
          await firebaseAdmin.updateUser(fbUser.uid, { emailVerified: true });
          user.firebaseUid = fbUser.uid;
          await user.save();
          console.log(`[Firebase Sync] Located user by email and updated emailVerified status to true for: ${email}`);
        } catch (lookErr) {
          if (lookErr.code === 'auth/user-not-found') {
            // User doesn't exist in Firebase Auth yet (e.g. registered before Firebase integration)
            fbUser = await firebaseAdmin.createUser({
              email,
              displayName: user.name,
              emailVerified: true
            });
            user.firebaseUid = fbUser.uid;
            await user.save();
            console.log(`[Firebase Sync] Created previously missing user in Firebase Auth and verified email for: ${email}`);
          } else {
            throw lookErr;
          }
        }
      }
    } catch (fbErr) {
      console.warn(`[Firebase Sync Warning] Could not sync emailVerified status to Firebase:`, fbErr.message);
    }
  }

  return {
    user: {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      avatarUrl: profile ? profile.avatarUrl : null
    },
    accessToken,
    refreshToken
  };
};

/**
 * Log in a user manually
 */
exports.login = async (email, password) => {
  const user = await db.User.findOne({ where: { email } });
  if (!user || user.authProvider !== 'local' || !user.password) {
    throw new AppError('Invalid email or password', 401);
  }

  const isPasswordCorrect = await bcrypt.compare(password, user.password);
  if (!isPasswordCorrect) {
    throw new AppError('Invalid email or password', 401);
  }

  // Check if user has verified status (has an active unused OTP code that wasn't verified yet)
  // Note: For this project, if they have not verified yet, we can ask them to verify,
  // but let's assume they can log in once they successfully complete OTP.
  // We check if they have at least one successfully used OTP.
  const hasVerified = await db.OtpCode.findOne({
    where: { userId: user.id, isUsed: true }
  });

  if (!hasVerified) {
    // Generate new OTP for them
    const newOtp = generateOTP();
    const expireAt = new Date(Date.now() + 15 * 60 * 1000);
    
    // Deactive old OTPs
    await db.OtpCode.update({ isUsed: true }, { where: { userId: user.id } });
    
    await db.OtpCode.create({
      code: newOtp,
      expireAt,
      isUsed: false,
      userId: user.id
    });

    console.log(`[OTP Verification] User not verified. Sent new code ${newOtp} for user: ${email}`);

    // Send verification email
    try {
      const htmlMessage = getEmailTemplate(newOtp, user.name, 'verification');

      await sendEmail({
        email: user.email,
        subject: 'Verify your Nike Account (4-digit OTP)',
        message: `Your verification code is ${newOtp}. It is valid for 15 minutes.`,
        html: htmlMessage
      });
    } catch (err) {
      console.error('Failed to send login verification email:', err);
      throw new AppError('There was an error sending the verification email. Please try again.', 500);
    }

    return {
      requiresVerification: true,
      email: user.email,
      message: 'Account not verified. Verification OTP sent.',
      otp: newOtp
    };
  }

  // Issue tokens
  const accessToken = generateAccessToken(user);
  const refreshToken = generateRefreshToken(user);

  const refreshExpiry = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
  await db.RefreshToken.create({
    token: refreshToken,
    userId: user.id,
    expireAt: refreshExpiry,
    isRevoked: false
  });

  const profile = await db.UserProfile.findOne({ where: { userId: user.id } });

  return {
    user: {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      avatarUrl: profile ? profile.avatarUrl : null
    },
    accessToken,
    refreshToken
  };
};

/**
 * Verify Google Firebase ID token and login/register
 */
exports.googleLogin = async (idToken) => {
  if (!idToken) {
    throw new AppError('Google ID token is required', 400);
  }

  let email, name, firebaseUid, picture;
  const isMock = idToken.startsWith('{') || idToken.includes('mock_');

  // 1. Try Firebase Admin SDK verification first
  if (firebaseAdmin && !isMock) {
    try {
      const decodedToken = await firebaseAdmin.verifyIdToken(idToken);
      email = decodedToken.email;
      name = decodedToken.name || decodedToken.displayName;
      firebaseUid = decodedToken.uid;
      picture = decodedToken.picture || decodedToken.photoURL;
      console.log(`[Firebase Sync] Verified Firebase ID Token for: ${email}`);
    } catch (error) {
      console.warn('[Firebase Sync Warning] Failed to verify Firebase token, trying Google tokeninfo fallback:', error.message);
    }
  }

  // 2. Fallback to Google TokenInfo API if not verified via Firebase Admin SDK
  if (!email) {
    try {
      const url = `https://oauth2.googleapis.com/tokeninfo?id_token=${idToken}`;
      const response = await fetch(url);
      const payload = await response.json();
      
      if (payload.error_description || !payload.email) {
        if (isMock) {
          const mockData = idToken.startsWith('{') ? JSON.parse(idToken) : { email: 'mocked_user@gmail.com', name: 'Mock Google User', sub: 'mock_google_sub_id_123' };
          email = mockData.email;
          name = mockData.name || 'Google User';
          firebaseUid = mockData.uid || mockData.sub || 'mock_google_uid';
          picture = mockData.picture || null;
        } else {
          throw new AppError('Invalid Google token: ' + (payload.error_description || 'Unknown error'), 401);
        }
      } else {
        email = payload.email;
        name = payload.name;
        firebaseUid = payload.sub; // Google profile ID fallback
        picture = payload.picture;
      }
    } catch (error) {
      if (error instanceof AppError) throw error;
      throw new AppError('Failed to verify Google ID token with provider', 401);
    }
  }

  // 3. Sync Google login user to Firebase Auth if active and not mock
  if (firebaseAdmin && !isMock) {
    try {
      let firebaseUser;
      try {
        firebaseUser = await firebaseAdmin.getUserByEmail(email);
        console.log(`[Firebase Sync] Found existing Google user in Firebase Auth: ${email}`);
      } catch (fbErr) {
        if (fbErr.code === 'auth/user-not-found') {
          firebaseUser = await firebaseAdmin.createUser({
            email,
            displayName: name,
            photoURL: picture,
            emailVerified: true
          });
          console.log(`[Firebase Sync] Created new Google user in Firebase Auth: ${email}`);
        } else {
          throw fbErr;
        }
      }
      firebaseUid = firebaseUser.uid;
    } catch (fbSyncErr) {
      console.error('[Firebase Sync Error] googleLogin service failed to sync to Firebase:', fbSyncErr.message);
    }
  }

  // Find or create user in MySQL
  let user = await db.User.findOne({ where: { email } });

  if (user) {
    // Canva-style account merging:
    // 1. Preserve 'local' authProvider if it exists (allows login via both Google and Password)
    // 2. Update firebaseUid if it is missing or changed
    let updated = false;
    if (user.firebaseUid !== firebaseUid) {
      user.firebaseUid = firebaseUid;
      updated = true;
    }
    if (!user.authProvider) {
      user.authProvider = 'google';
      updated = true;
    }
    if (updated) {
      await user.save();
    }
  } else {
    // Register new google user
    user = await db.User.create({
      name: name || 'Google User',
      email,
      authProvider: 'google',
      firebaseUid,
      role: 'user',
      isOnline: false
    });

    // Create profile
    await db.UserProfile.create({
      userId: user.id,
      avatarUrl: picture || null,
      avatarPublicId: null
    });
  }

  // Issue tokens
  const accessToken = generateAccessToken(user);
  const refreshToken = generateRefreshToken(user);

  const refreshExpiry = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
  await db.RefreshToken.create({
    token: refreshToken,
    userId: user.id,
    expireAt: refreshExpiry,
    isRevoked: false
  });

  const profile = await db.UserProfile.findOne({ where: { userId: user.id } });

  return {
    user: {
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
      avatarUrl: profile ? profile.avatarUrl : (picture || null)
    },
    accessToken,
    refreshToken
  };
};

/**
 * Refresh Access Token
 */
exports.refreshToken = async (token) => {
  if (!token) {
    throw new AppError('Refresh token is required', 400);
  }

  // Verify JWT signature
  let decoded;
  try {
    decoded = jwt.verify(token, process.env.JWT_REFRESH_SECRET);
  } catch (err) {
    throw new AppError('Invalid refresh token signature', 401);
  }

  // Find token in DB
  const storedToken = await db.RefreshToken.findOne({
    where: {
      token,
      isRevoked: false
    }
  });

  if (!storedToken) {
    throw new AppError('Refresh token is revoked or not found', 401);
  }

  if (new Date() > storedToken.expireAt) {
    throw new AppError('Refresh token has expired', 401);
  }

  const user = await db.User.findByPk(decoded.id);
  if (!user) {
    throw new AppError('User not found', 404);
  }

  // Issue fresh access token
  const accessToken = generateAccessToken(user);

  return {
    accessToken,
    refreshToken: token
  };
};

/**
 * Request Password Reset (Forgot Password)
 */
exports.forgotPassword = async (email) => {
  const user = await db.User.findOne({ where: { email } });
  if (!user) {
    throw new AppError('No user with this email found', 404);
  }

  // Generate reset OTP
  const otpCode = generateOTP();
  const expireAt = new Date(Date.now() + 15 * 60 * 1000);

  // Deactivate any old OTPs
  await db.OtpCode.update({ isUsed: true }, { where: { userId: user.id } });

  await db.OtpCode.create({
    code: otpCode,
    expireAt,
    isUsed: false,
    userId: user.id
  });

  console.log(`[Password Reset OTP] Generated code ${otpCode} for user: ${email}`);

  // Send password reset email
  try {
    const htmlMessage = getEmailTemplate(otpCode, user.name, 'reset');

    await sendEmail({
      email: user.email,
      subject: 'Nike Password Reset Verification (4-digit OTP)',
      message: `Your password reset code is ${otpCode}. It is valid for 15 minutes.`,
      html: htmlMessage
    });
  } catch (err) {
    console.error('Failed to send forgot password email:', err);
    throw new AppError('There was an error sending the password reset email. Please try again.', 500);
  }

  return {
    email: user.email,
    message: 'Reset OTP code generated.',
    otp: otpCode // Returned for easy assignments testing
  };
};

/**
 * Verify Password Reset OTP code
 */
exports.verifyResetOtp = async (email, code) => {
  const user = await db.User.findOne({ where: { email } });
  if (!user) {
    throw new AppError('User not found', 404);
  }

  const otp = await db.OtpCode.findOne({
    where: {
      userId: user.id,
      code,
      isUsed: false
    }
  });

  if (!otp) {
    throw new AppError('Invalid reset OTP code', 400);
  }

  if (new Date() > otp.expireAt) {
    throw new AppError('Reset code has expired', 400);
  }

  return { success: true };
};

/**
 * Reset Password with OTP Verification
 */
exports.resetPassword = async (email, code, newPassword) => {
  const user = await db.User.findOne({ where: { email } });
  if (!user) {
    throw new AppError('User not found', 404);
  }

  const otp = await db.OtpCode.findOne({
    where: {
      userId: user.id,
      code,
      isUsed: false
    }
  });

  if (!otp) {
    throw new AppError('Invalid reset OTP code', 400);
  }

  if (new Date() > otp.expireAt) {
    throw new AppError('Reset code has expired', 400);
  }

  // Hash new password
  const hashedPassword = await bcrypt.hash(newPassword, 12);
  user.password = hashedPassword;
  user.authProvider = 'local'; // Upgrade to local so they can now log in via password too
  await user.save();

  // Sync password reset to Firebase Auth if active
  if (firebaseAdmin && user.firebaseUid && !user.firebaseUid.startsWith('mock_')) {
    try {
      await firebaseAdmin.updateUser(user.firebaseUid, {
        password: newPassword
      });
      console.log(`[Firebase Sync] Updated password in Firebase Auth via reset for: ${user.email}`);
    } catch (fbErr) {
      console.warn(`[Firebase Sync Warning] Failed to update password in Firebase Auth via reset:`, fbErr.message);
    }
  }

  // Mark OTP as used
  otp.isUsed = true;
  await otp.save();

  // Revoke all refresh tokens
  await db.RefreshToken.update(
    { isRevoked: true },
    { where: { userId: user.id } }
  );

  return {
    message: 'Password has been reset successfully.'
  };
};

/**
 * Change Password for Logged-In User
 */
exports.changePassword = async (userId, currentPassword, newPassword) => {
  const user = await db.User.findByPk(userId);
  if (!user || user.authProvider !== 'local' || !user.password) {
    throw new AppError('Unauthorized or invalid user type', 401);
  }

  const isCorrect = await bcrypt.compare(currentPassword, user.password);
  if (!isCorrect) {
    throw new AppError('Current password is incorrect', 400);
  }

  user.password = await bcrypt.hash(newPassword, 12);
  await user.save();

  // Sync password change to Firebase Auth if active
  if (firebaseAdmin && user.firebaseUid && !user.firebaseUid.startsWith('mock_')) {
    try {
      await firebaseAdmin.updateUser(user.firebaseUid, {
        password: newPassword
      });
      console.log(`[Firebase Sync] Updated password in Firebase Auth for: ${user.email}`);
    } catch (fbErr) {
      console.warn(`[Firebase Sync Warning] Failed to update password in Firebase Auth:`, fbErr.message);
    }
  }

  // Revoke all other sessions
  await db.RefreshToken.update(
    { isRevoked: true },
    { where: { userId: user.id } }
  );

  return {
    message: 'Password changed successfully.'
  };
};

/**
 * Logout (Revoke refresh token)
 */
exports.logout = async (token) => {
  if (!token) {
    throw new AppError('Refresh token is required', 400);
  }

  const storedToken = await db.RefreshToken.findOne({ where: { token } });
  if (storedToken) {
    storedToken.isRevoked = true;
    await storedToken.save();
  }

  return {
    message: 'Logged out successfully.'
  };
};

/**
 * Withdraw / Delete User Account
 */
exports.withdraw = async (userId, reason) => {
  const user = await db.User.findByPk(userId);
  if (!user) {
    throw new AppError('User not found', 404);
  }

  // Delete user from Firebase Auth if active
  if (firebaseAdmin && user.firebaseUid && !user.firebaseUid.startsWith('mock_')) {
    try {
      await firebaseAdmin.deleteUser(user.firebaseUid);
      console.log(`[Firebase Sync] Deleted user from Firebase Auth: ${user.firebaseUid}`);
    } catch (fbErr) {
      console.warn(`[Firebase Sync Warning] Failed to delete user from Firebase Auth:`, fbErr.message);
    }
  }

  // Save email and feedback reason in deleted_users
  await db.DeletedUser.create({
    email: user.email,
    reason: reason || 'No reason provided',
    deletedAt: new Date()
  });

  // Delete user record (Cascade will delete user_profiles, otp_codes, refresh_tokens, carts, wishlists)
  await user.destroy();

  return {
    message: 'Account deleted successfully. Feedback logged.'
  };
};

/**
 * Retrieve user profile details
 */
exports.getProfile = async (userId) => {
  const user = await db.User.findByPk(userId, {
    attributes: ['id', 'name', 'email', 'authProvider', 'firebaseUid', 'role', 'isOnline'],
    include: [{
      model: db.UserProfile,
      as: 'profile',
      attributes: ['avatarUrl', 'avatarPublicId']
    }]
  });

  if (!user) {
    throw new AppError('User not found', 404);
  }

  return user;
};

/**
 * Update user profile details (name, avatarUrl)
 */
exports.updateProfile = async (userId, data) => {
  const user = await db.User.findByPk(userId);
  if (!user) {
    throw new AppError('User not found', 404);
  }

  // 1. Update name if provided
  if (data.name !== undefined) {
    if (!data.name || data.name.trim() === '') {
      throw new AppError('Name cannot be empty', 400);
    }
    user.name = data.name.trim();
  }

  await user.save();

  // 2. Update profile avatarUrl if provided
  let profile = await db.UserProfile.findOne({ where: { userId } });
  if (data.avatarUrl !== undefined) {
    if (!profile) {
      profile = await db.UserProfile.create({
        userId,
        avatarUrl: data.avatarUrl,
        avatarPublicId: null
      });
    } else {
      profile.avatarUrl = data.avatarUrl;
      await profile.save();
    }
  }

  // 3. Sync to Firebase Auth if active
  if (firebaseAdmin && user.firebaseUid && !user.firebaseUid.startsWith('mock_')) {
    try {
      const updateData = {};
      if (data.name !== undefined) updateData.displayName = user.name;
      if (data.avatarUrl !== undefined) updateData.photoURL = data.avatarUrl;

      if (Object.keys(updateData).length > 0) {
        await firebaseAdmin.updateUser(user.firebaseUid, updateData);
        console.log(`[Firebase Sync] Updated profile in Firebase Auth for: ${user.email}`);
      }
    } catch (fbErr) {
      console.warn(`[Firebase Sync Warning] Failed to update profile in Firebase Auth:`, fbErr.message);
    }
  }

  // Return refreshed profile
  return await exports.getProfile(userId);
};

