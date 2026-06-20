# Database Design: Nike E-Commerce App

This document defines the relational MySQL database schema to support the Nike Shoe Shopping application. It includes manual authentication (with 4-digit OTP verification), Google OAuth via Firebase, Cloudinary media storage (with delete tracking), product categories, order management, a dedicated payments log, notifications logs, and user deactivation audits.

*Note: Sequelize automatically manages `createdAt` and `updatedAt` columns for all tables; they are omitted from this document for readability.*

---

## 1. Core Logic Rules

### 1. OTP Code Generation
- **Requirement:** 4 digits, never starting with `0`.
- **Implementation:** Generated in Node.js by picking a random number between `1000` and `9999` (e.g. `Math.floor(1000 + Math.random() * 9000)`).

### 2. Cloudinary File Deletion
- Products have a primary thumbnail (`imageUrl`, `imagePublicId`).
- For product detail screens that show multiple photos (carousels), we use a separate one-to-many table (`product_images`) containing public IDs to handle deletions cleanly when shoes are modified.

### 3. Payments & ABA PayWay Status
- We use a dedicated `payments` table instead of storing payment columns inside `orders`.
- The `status` field in `orders` and `payments` is represented as a **VARCHAR** (not an ENUM) to allow storing raw response status codes/values directly as returned by the ABA PayWay API.

### 4. Dynamic Categories
- To avoid static ENUM constraints, shoe categories are kept in their own dedicated `categories` table.
- Products reference categories via `categoryId` foreign key.

---

## 2. Table Schemas

### 1. `users`
Stores active accounts for customers and admins.
- `id` (INT, Primary Key, Auto-Increment)
- `name` (VARCHAR(100), Not Null)
- `email` (VARCHAR(150), Unique, Not Null)
- `password` (VARCHAR(255), Nullable) - Nullable for Google OAuth users.
- `authProvider` (ENUM('local', 'google'), Default 'local')
- `firebaseUid` (VARCHAR(128), Nullable, Unique)
- `role` (ENUM('user', 'admin'), Default 'user')
- `isOnline` (BOOLEAN, Default false) - Managed via WebSockets (socket.io) to track active presence.

---

### 2. `user_profiles`
Stores personal display details (avatar picture) linked to each user.
- `id` (INT, Primary Key, Auto-Increment)
- `avatarUrl` (VARCHAR(500), Nullable)
  - Public Cloudinary URL of the user's avatar.
- `avatarPublicId` (VARCHAR(150), Nullable)
  - Cloudinary public ID needed to delete the avatar image.
- `userId` (INT, Foreign Key referencing `users.id`, Unique, On Delete Cascade)
  - One-to-one link mapping back to the user account.

---

### 3. `otp_codes`
Tracks manual user registration verification codes.
- `id` (INT, Primary Key, Auto-Increment)
- `code` (VARCHAR(4), Not Null) - Exactly 4 digits.
- `expireAt` (DATETIME, Not Null) - Expiration timestamp.
- `isUsed` (BOOLEAN, Default false)
- `userId` (INT, Foreign Key referencing `users.id`, On Delete Cascade)

---

### 4. `refresh_tokens`
Manages long-lived login sessions to prevent users from being logged out constantly.
- `id` (INT, Primary Key, Auto-Increment)
- `token` (VARCHAR(512), Unique, Not Null)
- `userId` (INT, Foreign Key referencing `users.id`, On Delete Cascade)
- `expireAt` (DATETIME, Not Null)
- `isRevoked` (BOOLEAN, Default false)

---

### 5. `categories`
Manages categories dynamically for the shoe catalog.
- `id` (INT, Primary Key, Auto-Increment)
- `name` (VARCHAR(50), Unique, Not Null) - e.g. `'Running'`, `'Training'`, `'Lifestyle'`, `'Basketball'`.
- `iconUrl` (VARCHAR(255), Nullable) - Optional icon badge URL.

---

### 6. `products`
Manages main shoe details.
- `id` (INT, Primary Key, Auto-Increment)
- `name` (VARCHAR(150), Not Null)
- `brand` (VARCHAR(50), Not Null, Default 'Nike')
- `price` (DECIMAL(10, 2), Not Null)
- `rating` (FLOAT, Default 0.0)
- `reviews` (INT, Default 0)
- `imageUrl` (VARCHAR(500), Not Null)
  - Public Cloudinary URL for the main thumbnail.
- `imagePublicId` (VARCHAR(150), Not Null)
  - Cloudinary public ID needed to delete the main image.
- `categoryId` (INT, Foreign Key referencing `categories.id`, On Delete Restrict)
  - Links to the product category.
- `colors` (VARCHAR(255), Not Null)
  - Comma-separated hex list (e.g. `"#0057FF,#E53935,#000000"`).
- `sizes` (VARCHAR(100), Not Null)
  - Comma-separated list of sizes (e.g. `"38,39,40,41,42,43,44"`).
- `description` (TEXT, Not Null)

---

### 7. `product_images`
One-to-many relationship with `products` for the product detail gallery carousel.
- `id` (INT, Primary Key, Auto-Increment)
- `productId` (INT, Foreign Key referencing `products.id`, On Delete Cascade)
- `imageUrl` (VARCHAR(500), Not Null)
- `imagePublicId` (VARCHAR(150), Not Null)

---

### 8. `carts`
Stores active items in each customer's cart.
- `id` (INT, Primary Key, Auto-Increment)
- `userId` (INT, Foreign Key referencing `users.id`, On Delete Cascade)
- `productId` (INT, Foreign Key referencing `products.id`, On Delete Cascade)
- `quantity` (INT, Default 1)
- `color` (VARCHAR(7), Not Null)
- `size` (INT, Not Null)

---

### 9. `wishlists`
Stores user favorites for the Favorites screen.
- `id` (INT, Primary Key, Auto-Increment)
- `userId` (INT, Foreign Key referencing `users.id`, On Delete Cascade)
- `productId` (INT, Foreign Key referencing `products.id`, On Delete Cascade)
- *Unique Constraint on (userId, productId)* to prevent duplicates.

---

### 10. `orders`
Stores order summaries after checkout.
- `id` (INT, Primary Key, Auto-Increment)
- `userId` (INT, Foreign Key referencing `users.id`, On Delete Restrict)
- `total` (DECIMAL(10, 2), Not Null)
- `status` (VARCHAR(50), Default 'Pending')

---

### 11. `order_items`
Stores line items purchased inside each transaction.
- `id` (INT, Primary Key, Auto-Increment)
- `orderId` (INT, Foreign Key referencing `orders.id`, On Delete Cascade)
- `productId` (INT, Foreign Key referencing `products.id`, On Delete Restrict)
- `name` (VARCHAR(150), Not Null)
- `price` (DECIMAL(10, 2), Not Null)
- `quantity` (INT, Not Null)
- `color` (VARCHAR(7), Not Null)
- `size` (INT, Not Null)

---

### 12. `payments`
Tracks transactions processed via the payment gateway.
- `id` (INT, Primary Key, Auto-Increment)
- `orderId` (INT, Foreign Key referencing `orders.id`, On Delete Cascade)
- `amount` (DECIMAL(10, 2), Not Null)
- `status` (VARCHAR(50), Not Null)
- `transaction_Id` (VARCHAR(150), Nullable)
- `paymentMethod` (VARCHAR(50), Default 'ABA PayWay')
- `remark` (VARCHAR(255), Nullable)
- `paidAt` (DATETIME, Nullable)

---

### 13. `notifications`
Stores live logs of user actions (order placement updates, drops, etc.) to feed the notification tab.
- `id` (INT, Primary Key, Auto-Increment)
- `userId` (INT, Foreign Key referencing `users.id`, On Delete Cascade)
- `title` (VARCHAR(100), Not Null)
- `message` (TEXT, Not Null)
- `time` (VARCHAR(50), Not Null)
- `icon` (VARCHAR(50), Not Null)
- `color` (VARCHAR(7), Not Null)

---

### 14. `deleted_users`
Tracks users who withdrew (deleted) their account, along with their feedback reason.
- `id` (INT, Primary Key, Auto-Increment)
- `email` (VARCHAR(150), Not Null)
- `reason` (TEXT, Nullable)
- `deletedAt` (DATETIME, Not Null)

---

### 15. `addresses`
Stores user-saved delivery locations with map geocoding details.
- `id` (INT, Primary Key, Auto-Increment)
- `userId` (INT, Foreign Key referencing `users.id`, On Delete Cascade)
- `title` (VARCHAR(50), Default 'Home', Not Null) - e.g. `'Home'`, `'Work'`.
- `addressLine` (TEXT, Not Null) - Formatted human-readable address line resolved via maps.
- `latitude` (DECIMAL(10, 8), Not Null) - Geographic latitude.
- `longitude` (DECIMAL(11, 8), Not Null) - Geographic longitude.
- `isDefault` (BOOLEAN, Default false, Not Null) - True if selected as the default shipping location.
