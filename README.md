# Nike Shoe Shopping E-Commerce Application

A premium, full-stack shoe shopping e-commerce application. This project is built as a collaborative team effort and organized as a monorepo containing a cross-platform mobile frontend (Flutter) and a relational database-backed web API service (Node.js/Express/MySQL).

---

## 👥 Team Members & Roles

* **[Member 1 Name]** — *Frontend Lead / Flutter Developer*
* **[Member 2 Name]** — *Backend Lead / API Developer*
* **[Member 3 Name]** — *UI/UX Designer & Project Coordinator*
*(Feel free to edit these roles and add your team member names)*

---

## 📂 Repository Structure

The project is split into two main directories:
* **`/frontend`**: Cross-platform Flutter mobile client app.
* **`/backend`**: Express REST API service with MySQL database backend (Sequelize ORM).

---

## ✨ Key Features

### 1. Authentication & Security
* **Manual Sign-In & Sign-Up**: Password hashing using `bcryptjs` and OTP verification via a 4-digit code.
* **Google OAuth**: Full Firebase Authentication console integration for Google sign-in.
* **Canva-Style Account Merging**: Enables users to login using Google or their email/password coexisting on the same account.
* **Tokens**: Short-lived JWT Access Tokens and long-lived database-backed Refresh Tokens with automated daily sweeps.

### 2. Product Catalog & Admin Console
* **Catalog Browsing**: Real-time search, price boundaries filtering, sorting (top rated, reviews, price), and offset pagination.
* **Variation Selectors**: Rounded multi-select chip controls for sizes and colors.
* **Admin Dashboard**: Panel for administrators to perform CRUD operations (add, edit, delete products and categories) and upload images.
* **Media Uploads**: Cloudinary integration using memory buffers to stream profile avatars and product images into isolated cloud folders.

### 3. Shopping Cart & Wishlist
* **Cart Management**: Real-time quantity counters, unit calculations, and size/color selection validations.
* **Interactive Favorites**: Live wishlist heart triggers with floating snackbar confirmations.

### 4. Shipping & Location Picker
* **Map Picker**: OpenStreetMap integration via `flutter_map` allowing users to drag-select coordinates on a map.
* **Reverse Geocoding**: Automatic conversion of selected map coordinates to a human-readable text address via the Nominatim API.

### 5. Payments & Webhooks
* **ABA PayWay Sandbox**: Generates secure checkout parameters, hashes signature credentials using HMAC-SHA512, and triggers local webviews.
* **Webhooks & Auto-polling**: Receives asynchronous gateway callbacks to complete payments and updates DB orders.
* **Real-time Order Alerts**: Formatted Telegram alert messages dispatched directly to a shared store tracking group chat upon confirmation.

---

## 🤝 Team Collaboration Workflow

### 1. Security & Credentials Sharing
> [!WARNING]
> Do NOT commit sensitive credentials to GitHub. Both the root `.gitignore` and `backend/.gitignore` files are configured to block secret files.
* **Backend Configurations**: Copy `backend/.env.example` into a local `backend/.env` file. Share database passwords, API credentials, and Telegram tokens securely with teammates via private chat channels.
* **Frontend Configurations**: Download `google-services.json` from your team's shared Firebase Console and place it locally in `frontend/android/app/google-services.json`.

### 2. Git Branching Guidelines
When working on new features, follow standard branching practices:
* Create a feature branch off `main`: `git checkout -b feature/your-feature-name`
* Keep pull requests small and focused.
* Perform a local code analysis before committing:
  ```bash
  cd frontend
  flutter analyze
  ```

---

## 🛠️ Local Setup & Installation

### Prerequisite Checklist
* Flutter SDK (v3.0.0+)
* Node.js (v18.0.0+)
* MySQL database instance (local or cloud)

---

### 1. Backend Service Configuration
1. Navigate to the backend directory:
   ```bash
   cd backend
   ```
2. Install NodeJS package dependencies:
   ```bash
   npm install
   ```
3. Create your environment variables file:
   * Copy `.env.example` to `.env`
   * Fill in your database configuration (host, username, password, port).
   * Fill in your Cloudinary API credentials.
   * Fill in your Google/Firebase Auth keys.
   * Fill in your Telegram Bot Token and Chat ID.
4. Run migrations and seed default products/categories:
   ```bash
   npm run migrate
   node seed.js
   ```
5. Start the development server (auto-reloading via Nodemon):
   ```bash
   npm run dev
   ```
   *The server runs locally by default on `http://localhost:3000`.*

---

### 2. Frontend Mobile Client Setup
1. Navigate to the frontend directory:
   ```bash
   cd frontend
   ```
2. Register your local debug SHA-1 key in Firebase Console and download the Android client config file.
3. Place your `google-services.json` file under:
   `frontend/android/app/google-services.json`
4. Pull Dart packages and dependencies:
   ```bash
   flutter pub get
   ```
5. Run the mobile application (ensure your Android Emulator/iOS Simulator is running):
   ```bash
   flutter run -d <emulator-number>
   ```

---

## 💻 Developer Utility Scripts

Located in the `backend/scratch/` folder, these scripts help test and manage your project locally:
* **`make_admin.js`**: Promotes any registered user to an administrator (e.g. `node scratch/make_admin.js email@example.com`).
* **`test_full_stack_payment.js`**: An integration script simulating cart additions, checkouts, payment initialization, and webhook callbacks.
* **`test_payments.js`**: Directly tests payment initiation hashes and updates statuses in the database.
* **`test_aba_qr.js` & `test_aba_qr_hash.js`**: Validates connection and checks signature encryption matching against the ABA sandbox gateway.

