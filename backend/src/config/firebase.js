'use strict';

const { initializeApp, cert } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const fs = require('fs');
const path = require('path');

const serviceAccountPath = path.join(__dirname, 'firebase-service-account.json');
let firebaseAuth = null;

if (fs.existsSync(serviceAccountPath)) {
  try {
    const serviceAccount = require(serviceAccountPath);
    const app = initializeApp({
      credential: cert(serviceAccount)
    });
    console.log('🔥 Firebase Admin SDK initialized successfully.');
    firebaseAuth = getAuth(app);
  } catch (error) {
    console.error('❌ Failed to initialize Firebase Admin SDK:', error.message);
  }
} else {
  console.log('⚠️ Firebase Service Account Key not found. Syncing is disabled.');
}

module.exports = firebaseAuth;
