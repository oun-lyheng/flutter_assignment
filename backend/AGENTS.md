# Nike E-Commerce Backend Context & Guidelines

## 1. Project Overview
A Node.js & Express REST API backend utilizing Sequelize ORM and MySQL to support the Nike Shoe Shopping mobile application (Flutter). It integrates Firebase Google Auth + manual login, Cloudinary image storage, ABA PayWay sandbox payments, and Telegram Bot order notifications.

---

## 2. Tech Stack
- Runtime: Node.js (v22)
- Framework: Express.js
- ORM: Sequelize
- Database: MySQL (hosted on Aiven)
- Image Storage: Cloudinary
- Notifications: Telegram Bot API (fetch request)
- Payments: ABA PayWay (HMAC-SHA512 hashing)

---

## 3. Database Schema (13 Tables)
1. **users:** id, name, email, password, authProvider (local, google), firebaseUid, role (user, admin), createdAt, updatedAt
2. **otp_codes:** id, code (4 digits, no zero start), expireAt, isUsed, userId, createdAt, updatedAt
3. **refresh_tokens:** id, token, userId, expireAt, isRevoked, createdAt, updatedAt
4. **categories:** id, name, iconUrl, createdAt, updatedAt
5. **products:** id, name, brand, price, rating, reviews, imageUrl, imagePublicId, categoryId, colors, sizes, description, createdAt, updatedAt
6. **product_images:** id, productId, imageUrl, imagePublicId, createdAt, updatedAt
7. **carts:** id, userId, productId, quantity, color, size, createdAt, updatedAt
8. **wishlists:** id, userId, productId, createdAt, updatedAt (Unique: userId + productId)
9. **orders:** id, userId, total, status (VARCHAR, default 'Pending'), createdAt, updatedAt
10. **order_items:** id, orderId, productId, name, price, quantity, color, size, createdAt, updatedAt
11. **payments:** id, orderId, amount, status (VARCHAR), transaction_Id, paymentMethod, remark, paidAt, createdAt, updatedAt
12. **notifications:** id, userId, title, message, time, icon, color, createdAt, updatedAt
13. **deleted_users:** id, email, reason, deletedAt

---

## 4. Feature Endpoints

### Auth
- `POST /api/auth/register` (Register manual user $\rightarrow$ Sends 4-digit OTP)
- `POST /api/auth/verify-otp` (Submits OTP $\rightarrow$ Verifies and logs in user immediately)
- `POST /api/auth/login` (Manual login, returns access/refresh tokens)
- `POST /api/auth/google` (Verifies Firebase Google ID token $\rightarrow$ Logs in or registers user)
- `POST /api/auth/refresh` (Issues new access token via refresh token)
- `POST /api/auth/forgot-password` (Forgot password $\rightarrow$ Sends OTP)
- `POST /api/auth/reset-password` (Verify OTP and changes password)
- `PATCH /api/auth/change-password` (Changes password for authenticated users)
- `POST /api/auth/logout` (Revokes refresh token)
- `DELETE /api/auth/withdraw` (Deletes user account and records reason in `deleted_users`)

### Products & Categories
- `GET /api/categories` (Fetch categories)
- `GET /api/products` (Fetch products, supports search & category filtering)
- `GET /api/products/:id` (Fetch shoe detail with gallery images)
- `POST /api/admin/products` (Admin only: Add new product with Cloudinary image upload)
- `PUT /api/admin/products/:id` (Admin only: Update product details)
- `DELETE /api/admin/products/:id` (Admin only: Delete product and Cloudinary image assets)

### Cart & Wishlist
- `GET /api/cart` (Fetch user's cart)
- `POST /api/cart` (Add item to cart)
- `PATCH /api/cart/:cartId` (Update cart quantity)
- `DELETE /api/cart/:cartId` (Remove item from cart)
- `GET /api/wishlist` (Fetch user favorites)
- `POST /api/wishlist/:productId` (Toggle product favorite status)

### Orders & Payments
- `POST /api/orders/checkout` (Create pending order and initiate checkout)
- `POST /api/payments/initiate` (Generates ABA PayWay checkout signature and hash)
- `POST /api/payments/webhook` (PayWay webhook callback $\rightarrow$ Confirms payment, triggers Telegram notification bot)
- `GET /api/orders/me` (Fetch my orders history)

### Notifications
- `GET /api/notifications` (Fetch user notification alerts)
- `PATCH /api/notifications/mark-read` (Mark all notifications as read)

---

## 5. Main Business Logic Rules

### OTP Generation
- Length: Exactly 4 digits.
- Condition: Must not start with `0`.
- Code: `Math.floor(1000 + Math.random() * 9000).toString()`

### File Storage (Cloudinary)
- Store `imagePublicId` along with `imageUrl` in the DB.
- Delete the old asset in Cloudinary using `cloudinary.uploader.destroy(publicId)` before updating or deleting product records.

### Payment Webhook & Telegram Alerts
- ABA PayWay payload returns status code in `status` parameter. 
- Save this status as a VARCHAR string in `payments` and `orders` tables.
- If status is successful, update order to `'Paid'`, log transaction details, create a notification row, and trigger Telegram notification:
  ```javascript
  const message = `🔔 *New Order Paid!*\n👤 *Customer:* ${user.name}\n💰 *Total:* $${order.total}\n🛍️ *Items:*\n${items}`;
  await fetch(`https://api.telegram.org/bot${process.env.TELEGRAM_BOT_TOKEN}/sendMessage`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ chat_id: process.env.TELEGRAM_CHAT_ID, text: message, parse_mode: 'Markdown' })
  });
  ```