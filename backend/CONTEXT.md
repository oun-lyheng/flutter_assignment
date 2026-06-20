# Nike E-Commerce App Backend Context

## 1. Project Overview
This is the backend server for the **Nike E-Commerce Shoe Shopping** mobile application (built in Flutter). It handles user authentication (manual email/password + Firebase Google OAuth), product catalog search & filtering, dynamic categories, cart state persistence, user favorites/wishlists, ABA PayWay payment signatures & webhooks, Cloudinary image storage, and Telegram Bot order notifications.

---

## 2. Tech Stack
- **Runtime:** Node.js (v22.16.0)
- **Framework:** Express.js (v5)
- **ORM:** Sequelize (v6)
- **Database:** MySQL (Cloud hosted on Aiven, supports SSL)
- **Authentication:** JWT (Short-lived Access Token + 7-day Refresh Token stored in Database)
- **File Storage:** Cloudinary
- **External Notifications:** Telegram Bot API (using global `fetch`)
- **Payment Integration:** ABA PayWay Sandbox (hashing signature verification & webhook callbacks)

---

## 3. Directory & File Structure
```text
backend/
├── docs/
│   └── database.md             # Complete MySQL table schema and column details
├── src/
│   ├── config/
│   │   └── db.js               # Sequelize configuration loading connection details
│   ├── features/               # Feature-based modular structure
│   │   ├── auth/
│   │   │   ├── auth.controller.js
│   │   │   ├── auth.routes.js
│   │   │   └── auth.service.js
│   │   ├── products/
│   │   ├── cart/
│   │   ├── wishlist/
│   │   ├── orders/
│   │   └── notifications/
│   ├── middlewares/
│   │   ├── authMiddleware.js   # Protects secure endpoints
│   │   └── errorMiddleware.js  # Global Express error parser
│   ├── models/                 # Sequelize model file declarations
│   ├── utils/
│   │   ├── appError.js         # Custom AppError extending Error class
│   │   └── catchAsync.js       # Asynchronous routing error wrapper
│   └── migrations/             # Sequelize database migrations
├── server.js                   # Application bootstrap
└── .env                        # Private environment variables
```

---

## 4. Key Core Rules
- **No Try-Catch Blocks:** Controller methods must be wrapped in `catchAsync` to bubble all errors to the global handler.
- **Global Error Handling:** Throw operational errors using `throw new AppError(message, statusCode)`.
- **AI Feature Documentation:** For every feature implemented, you MUST create or update a documentation file in `backend/docs/` (e.g. `docs/auth_feature.md`) explaining files created, logic flow, and testing commands.
- **Create Then Fetch:** On record insertions, execute `Model.create()` followed by `Model.findOne()` with eager-loaded associations before returning.
- **Security:** Always exclude user `password` details from HTTP response payloads.
- **OTP Generation:** 4-digit numeric code generator (never starting with `0`) for email verification:
  ```javascript
  const code = Math.floor(1000 + Math.random() * 9000).toString();
  ```
- **Cloudinary Cleanup:** Always save the main product and gallery images with their `imagePublicId` to delete old assets from Cloudinary when records are updated or deleted.
- **Telegram Bot Order Alert:** On successful payment webhook confirmation, send a Markdown message detailing the order items, customer, and date to the Telegram group chat.
