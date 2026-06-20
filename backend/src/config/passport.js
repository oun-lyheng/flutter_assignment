const passport = require('passport');
const GoogleStrategy = require('passport-google-oauth20').Strategy;
const db = require('../models');
const firebaseAdmin = require('./firebase');

passport.use(new GoogleStrategy({
    clientID: process.env.GOOGLE_CLIENT_ID,
    clientSecret: process.env.GOOGLE_CLIENT_SECRET,
    callbackURL: process.env.GOOGLE_CALLBACK_URL
  },
  async (accessToken, refreshToken, profile, done) => {
    try {
      const email = profile.emails[0].value;
      const name = profile.displayName;
      let firebaseUid = profile.id; // Fallback
      const avatarUrl = profile.photos && profile.photos[0] ? profile.photos[0].value : null;

      // Sync with Firebase Authentication if configured
      if (firebaseAdmin) {
        try {
          let firebaseUser;
          try {
            firebaseUser = await firebaseAdmin.getUserByEmail(email);
            console.log(`[Firebase Sync] Found user in Firebase Auth: ${email}`);
          } catch (fbErr) {
            if (fbErr.code === 'auth/user-not-found') {
              firebaseUser = await firebaseAdmin.createUser({
                email,
                displayName: name,
                photoURL: avatarUrl,
                emailVerified: true
              });
              console.log(`[Firebase Sync] Created user in Firebase Auth: ${email}`);
            } else {
              throw fbErr;
            }
          }
          firebaseUid = firebaseUser.uid;
        } catch (fbSyncErr) {
          console.error('[Firebase Sync Error] Passport callback failed to sync to Firebase:', fbSyncErr.message);
          // Keep google profile.id as fallback firebaseUid to avoid crashing login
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
        user = await db.User.create({
          name,
          email,
          authProvider: 'google',
          firebaseUid,
          role: 'user',
          isOnline: false
        });

        await db.UserProfile.create({
          userId: user.id,
          avatarUrl,
          avatarPublicId: null
        });
      }

      return done(null, user);
    } catch (err) {
      return done(err, null);
    }
  }
));

passport.serializeUser((user, done) => {
  done(null, user.id);
});

passport.deserializeUser(async (id, done) => {
  try {
    const user = await db.User.findByPk(id);
    done(null, user);
  } catch (err) {
    done(err, null);
  }
});
