# User Authentication & Verification Feature

## Feature Goal
This feature implements user onboarding and session management for the Nike Shoe shopping mobile application (Flutter). It supports the **Sign In Screen**, **OTP Verification Modal**, **Sign Up Screen**, **Profile Details Screen** (with change password & account deletion), and **Google Firebase integration**.

---

## Files Created/Modified

- **Services**: [auth.service.js](../src/features/auth/auth.service.js)
- **Controllers**: [auth.controller.js](../src/features/auth/auth.controller.js)
- **Middleware**: [auth.middleware.js](../src/features/auth/auth.middleware.js)
- **Routes**:
  - [auth.routes.js](../src/features/auth/auth.routes.js) (API endpoints)
  - [auth.callback.routes.js](../src/features/auth/auth.callback.routes.js) (Google OAuth callback redirect route)
- **Models**:
  - [user.js](../src/models/user.js)
  - [user_profile.js](../src/models/user_profile.js)
  - [otp_code.js](../src/models/otp_code.js)
  - [refresh_token.js](../src/models/refresh_token.js)
  - [deleted_user.js](../src/models/deleted_user.js)
- **Server Core**: [server.js](../server.js)
- **Utilities / Cron**: [tokenCleanup.js](../src/utils/tokenCleanup.js)

---

## Technical Flow (Step-by-Step)

### A. User Manual Registration
1. Flutter client sends a JSON payload to `POST /api/auth/register`.
2. Router directs the request to `authController.register` wrapped in `catchAsync`.
3. Controller validates input and invokes `authService.register`.
4. Service verifies the email isn't in use, hashes the password using `bcryptjs`, writes a record to `users`, and creates a linked empty profile in `user_profiles`.
5. Service generates a 4-digit code (non-zero start), writes it to `otp_codes`, and prints it to the console.
6. Returns standard success JSON structure containing the generated OTP code for assignment development testing.

### B. User OTP Verification
1. Flutter client posts email and verification code to `POST /api/auth/verify-otp`.
2. Router forwards request to `authController.verifyOtp`.
3. Controller triggers `authService.verifyOtp`.
4. Service validates code match, ensures it isn't expired, and marks the OTP as used.
5. Service signs short-lived Access token (JWT) and long-lived Refresh token, saves the refresh token in `refresh_tokens`, and returns tokens alongside user model.

### C. WebSockets Presence Tracking
1. Flutter client initiates a socket connection to the server port `3000`.
2. The server socket middleware verifies the JWT token query parameter.
3. Upon connection, the server updates `isOnline = true` in the `users` table and broadcasts `userPresence` status.
4. Upon disconnect, the server updates `isOnline = false` and broadcasts off status.

### D. Expired Token Cleanup (Cron Job)
1. On boot, the server initializes the background cleanup service (`tokenCleanup.js`).
2. An immediate database query is executed to destroy any refresh tokens where `expireAt` has passed.
3. Using `node-cron`, a daily task is scheduled to run every day at midnight (`0 0 * * *`) to automatically sweep and delete expired tokens from the `refresh_tokens` table.

### E. User Profile Management
1. Flutter client sends a request to `GET /api/auth/me` to retrieve current session profile information. Controller calls `authService.getProfile(userId)` which retrieves the user record with the associated `UserProfile` info (avatar URL).
2. Flutter client updates fields by posting `{ name, avatarUrl }` to `PATCH /api/auth/profile`. Service updates the local user table, the `UserProfile` table, and syncs display name and photo details to Firebase Authentication console if active.

---

## Canva-Style Account Merging & Firebase Sync

To provide a premium and seamless onboarding experience similar to Canva's registration model, we implemented a robust account merging mechanism with Firebase Authentication:

### 1. Merging & Password Coexistence (Canva Model)
- **Account Linking**: If a user first registers manually (email/password) and later signs in via Google OAuth using the same email, the system **keeps** their `local` credentials intact. It does **not** overwrite the `authProvider` to `google`.
- **Dual Login Methods**: Because the email ownership is verified by Google during the OAuth/ID token handshake, the account is securely linked. The user can log in using **both** their password and their Google account.
- **Provider Upgrade Flow**: If a user initially registers via Google and later wishes to log in using a password, they can trigger the password reset flow (`POST /api/auth/forgot-password`). Once they set a password via email OTP validation, their `authProvider` is upgraded to `local`, enabling both manual password login and Google authentication.

### 2. Synchronization Flow with Firebase Auth
The backend keeps MySQL and Firebase Auth in sync across all authentication actions:
- **Registration**: Creating an account manually creates a counterpart user in Firebase Auth with `emailVerified: false`.
- **OTP Verification**: Verifying the OTP upgrades the Firebase user's status to `emailVerified: true` and links their Firebase UID to MySQL.
- **Google Sign-In**: Both web redirect and mobile POST login verify the identity, sync the user to Firebase Auth, and store the generated Firebase UID in MySQL.
- **Account Withdrawal**: Deleting a user deletes their record in MySQL and issues a cascade delete to wipe their account from Firebase Auth.

---

## How to Test / Verification

You can verify the endpoints locally by starting the server with `npm run dev` and executing the following `curl` calls:

### 1. Manual Registration
```bash
curl -X POST http://localhost:3000/api/auth/register \
  -H "Content-Type: application/json" \
  -d '{"name": "Developer Test", "email": "devtest@gmail.com", "password": "password123"}'
```
*Expected Response:* A success JSON payload including `otp` (e.g. `"4821"`).

### 2. Verify OTP Registration
```bash
curl -X POST http://localhost:3000/api/auth/verify-otp \
  -H "Content-Type: application/json" \
  -d '{"email": "devtest@gmail.com", "code": "THE_OTP_FROM_STEP_1"}'
```
*Expected Response:* A success payload containing `accessToken` and `refreshToken`.

### 3. Log In
```bash
curl -X POST http://localhost:3000/api/auth/login \
  -H "Content-Type: application/json" \
  -d '{"email": "devtest@gmail.com", "password": "password123"}'
```
*Expected Response:* Standard payload with fresh tokens.

### 4. Fetch Current User Profile Info
```bash
curl -X GET http://localhost:3000/api/auth/me \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 5. Update Profile details
```bash
curl -X PATCH http://localhost:3000/api/auth/profile \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name": "New Full Name", "avatarUrl": "https://example.com/new-pic.jpg"}'
```
