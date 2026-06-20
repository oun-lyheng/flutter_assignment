# Checkout & Order Management Feature

## Feature Goal
This feature implements checkout processing, payment simulations, and order history tracking for the Nike Shoe shopping mobile application (Flutter). It supports the **Checkout Screen**, **Payment Screen** (integrating with mock confirmations or ABA PayWay), and the **Orders History Screen**.

---

## Files Created/Modified

- **Services**: [orders.service.js](../src/features/orders/orders.service.js)
- **Controllers**: [orders.controller.js](../src/features/orders/orders.controller.js)
- **Routes**: [orders.routes.js](../src/features/orders/orders.routes.js)
- **Models**:
  - [order.js](../src/models/order.js)
  - [order_item.js](../src/models/order_item.js)
  - [payment.js](../src/models/payment.js)
- **Server Core**: [server.js](../server.js)

---

## Technical Flow (Step-by-Step)

### A. Checkout Cart
1. Flutter client sends `POST /api/orders/checkout`.
2. Router verifies authorization via the `protect` middleware.
3. Request is directed to `ordersController.checkout` wrapped in `catchAsync`.
4. Controller calls `ordersService.checkout(userId)`.
5. Service executes inside a **database transaction**:
   - Fetches the user's active cart items.
   - Calculates the total amount.
   - Creates a new `Order` with `status = 'Pending'`.
   - Creates a matching list of `OrderItem` entries, capturing the shoe name, unit price, quantity, size, and color selections.
   - Inserts a default `Payment` record linked to the order with `'Pending'` status and a temporary unique transaction ID.
   - Clears the user's cart items.
   - Generates an **"Order Placed Successfully"** notification in the user's notification center.
6. Returns the completed order details along with its items and payment status.

### B. Confirm Payment
1. Flutter client completes payment via the mobile payment SDK (e.g. ABA PayWay) and sends a request to `POST /api/orders/:id/pay` with payload:
   ```json
   {
     "paymentMethod": "ABA PayWay",
     "transactionId": "real_txn_aba_99999",
     "apipaywayRef": "ABA_REF_123456",
     "rawResponse": { "status": "SUCCESS", "code": 200 }
   }
   ```
2. Controller triggers `ordersService.payOrder`.
3. Service updates the `Order` status to `'Completed'` and the linked `Payment` status to `'Paid'`, recording transaction references.
4. Generates a **"Payment Successful"** green notification for the user.
5. Returns updated order and payment details.

### C. Retrieve Order History
1. Flutter client sends `GET /api/orders` to list order history, or `GET /api/orders/:id` to retrieve details.
2. Service fetches the orders belonging to the user sorted by date (`DESC`), eager-loading order items and payment status.

---

## How to Test / Verification

Start the backend (`npm run dev`) and test using cURL (passing a valid `Bearer <Token>`):

### 1. Checkout Cart
```bash
curl -X POST http://localhost:3000/api/orders/checkout \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```
*Expected Response:* A success response containing the Order, items, and pending Payment records.

### 2. Confirm Payment
```bash
curl -X POST http://localhost:3000/api/orders/ORDER_ID/pay \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"paymentMethod": "ABA PayWay", "transactionId": "aba_txn_998811", "apipaywayRef": "REF_999"}'
```

### 3. Fetch Orders History
```bash
curl -X GET http://localhost:3000/api/orders \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```
