# Wishlist Feature

## Feature Goal
This feature implements favorite/wishlist management (adding products to wishlist, listing user favorites, and removing them) for the Nike Shoe shopping mobile application (Flutter). It supports the **Favorites Screen** and toggling the favorite heart icon on the **Product Detail Screen** and **Product Cards**.

---

## Files Created/Modified

- **Services**: [wishlist.service.js](../src/features/wishlist/wishlist.service.js)
- **Controllers**: [wishlist.controller.js](../src/features/wishlist/wishlist.controller.js)
- **Routes**: [wishlist.routes.js](../src/features/wishlist/wishlist.routes.js)
- **Models**: [wishlist.js](../src/models/wishlist.js)
- **Server Core**: [server.js](../server.js)

---

## Technical Flow (Step-by-Step)

### A. Add Product to Wishlist
1. Flutter client sends a request to `POST /api/wishlist` with payload:
   ```json
   {
     "productId": 1
   }
   ```
2. The route verifies authentication using the `protect` middleware.
3. The request is routed to `wishlistController.addToWishlist` wrapped in `catchAsync`.
4. The controller validates that `productId` is present and invokes `wishlistService.addToWishlist`.
5. The service:
   - Verifies the product exists.
   - Checks if the product is already in the user's wishlist (unique index validation). If not, creates a new entry mapping `userId` and `productId`. If it is, gracefully returns the existing item (idempotent action).
6. Returns the wishlist item eager-loaded with product details.

### B. List User's Wishlist
1. Flutter client sends `GET /api/wishlist`.
2. Controller calls `wishlistService.getWishlist(req.user.id)`.
3. Service queries MySQL for all wishlist items belonging to the user, eager-loading product info.
4. Returns a JSON success response listing user's favorites.

### C. Remove Product from Wishlist
1. Flutter client sends `DELETE /api/wishlist/:productId`.
2. Controller forwards to `wishlistService.removeFromWishlist(userId, productId)`.
3. Service finds and destroys the wishlist mapping for the user/product, returning a success message.

---

## How to Test / Verification

Run your local development server (`npm run dev`) and test with the following `curl` calls (include a valid `Bearer <Token>` in the headers):

### 1. Add to Wishlist
```bash
curl -X POST http://localhost:3000/api/wishlist \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"productId": 1}'
```

### 2. View Wishlist
```bash
curl -X GET http://localhost:3000/api/wishlist \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 3. Remove from Wishlist
```bash
curl -X DELETE http://localhost:3000/api/wishlist/1 \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```
