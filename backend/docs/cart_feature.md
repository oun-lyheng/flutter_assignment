# Shopping Cart Feature

## Feature Goal
This feature implements cart management (adding items, listing items, changing quantities, and removing items) for the Nike Shoe shopping mobile application (Flutter). It supports the **Cart Screen** and **Product Detail Screen** (adding a selected color, size, and quantity to the cart).

---

## Files Created/Modified

- **Services**: [cart.service.js](../src/features/cart/cart.service.js)
- **Controllers**: [cart.controller.js](../src/features/cart/cart.controller.js)
- **Routes**: [cart.routes.js](../src/features/cart/cart.routes.js)
- **Models**: [cart.js](../src/models/cart.js)
- **Server Core**: [server.js](../server.js)

---

## Technical Flow (Step-by-Step)

### A. Add Item to Cart
1. Flutter client sends a request to `POST /api/cart` with payload:
   ```json
   {
     "productId": 1,
     "quantity": 2,
     "color": "#FFFFFF",
     "size": 7
   }
   ```
2. The route verifies authentication using the `protect` middleware.
3. The request is routed to `cartController.addToCart` wrapped in `catchAsync`.
4. The controller validates that `productId`, `color`, and `size` are present, then calls `cartService.addToCart`.
5. The service:
   - Verifies the product exists.
   - Parses product colors and sizes to validate the user's selection.
   - Checks if a cart item with the same user, product, color, and size already exists. If yes, increments quantity; otherwise, inserts a new cart record.
6. Returns the added/updated cart item eager-loaded with product details.

### B. List User's Cart
1. Flutter client sends `GET /api/cart`.
2. Controller calls `cartService.getCart(req.user.id)`.
3. Service queries MySQL for all cart items belonging to the user, eager-loading product info.
4. Returns a JSON success response listing the cart items.

### C. Update Item Quantity
1. Flutter client sends `PATCH /api/cart/:id` with `{ "quantity": 3 }`.
2. Controller forwards to `cartService.updateQuantity(userId, cartItemId, quantity)`.
3. Service ensures the cart item exists and belongs to the user, updates the quantity, and returns the updated record.

### D. Remove Item from Cart
1. Flutter client sends `DELETE /api/cart/:id`.
2. Controller forwards to `cartService.removeFromCart(userId, cartItemId)`.
3. Service destroys the cart record and returns a success message.

---

## How to Test / Verification

Run your local development server (`npm run dev`) and test with the following `curl` calls (include a valid `Bearer <Token>` in the headers):

### 1. Add to Cart
```bash
curl -X POST http://localhost:3000/api/cart \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"productId": 1, "quantity": 1, "color": "#FFFFFF", "size": 7}'
```

### 2. View Cart
```bash
curl -X GET http://localhost:3000/api/cart \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

### 3. Update Cart Item Quantity
```bash
curl -X PATCH http://localhost:3000/api/cart/CART_ITEM_ID \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"quantity": 5}'
```

### 4. Delete Cart Item
```bash
curl -X DELETE http://localhost:3000/api/cart/CART_ITEM_ID \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```
