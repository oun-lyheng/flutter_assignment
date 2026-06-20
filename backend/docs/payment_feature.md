# ABA PayWay Sandbox Payment Feature

## Feature Goal
This feature implements payment processing using the ABA PayWay Sandbox for the Nike Shoe shopping mobile application (Flutter). It supports initiating a payment (generating digital signature hash, formatting base64 order items, and creating checkout URLs) and handling the payment success/failure pushback webhook from ABA PayWay (verifying digital signatures, updating DB records, pushing user-facing alerts, and alerting a Telegram tracking group).

---

## Files Created/Modified

- **Services**: [payment.service.js](../src/features/payment/payment.service.js)
- **Controllers**: [payment.controller.js](../src/features/payment/payment.controller.js)
- **Routes**: [payment.route.js](../src/features/payment/payment.route.js)
- **Server Core**: [server.js](../server.js)

---

## Technical Flow (Step-by-Step)

### A. Initiate Payment Checkout
1. The Flutter mobile application sends a request to `POST /api/payments/initiate` with the payload:
   ```json
   {
     "orderId": 4,
     "phone": "098765432",
     "return_url": "https://example.com/success",
     "cancel_url": "https://example.com/cancel",
     "continue_success_url": "https://example.com/success"
   }
   ```
2. The route checks authentication using the `protect` middleware.
3. The request is routed to `paymentController.initiatePayment` wrapped in `catchAsync`.
4. The controller validates that `orderId` is present, then calls `paymentService.initiatePayment`.
5. The service:
   - Fetches the order with items and payment models.
   - Splits the customer name into `firstname` and `lastname`.
   - Encodes order items to a Base64-encoded JSON string array.
   - Generates request time (`req_time`) and a unique transaction ID (`tran_id`).
   - Updates the associated `payments` table row with the generated `tran_id`.
   - Generates the HMAC-SHA512 digital signature using the `ABA_PAYWAY_API_KEY`.
6. Returns the checkout parameters along with the sandboxed checkout URL.

### B. Payment Webhook Callback
1. Upon transaction completion, the ABA PayWay Sandbox sends an asynchronous callback `POST` request to `/api/payments/webhook`.
2. The request runs public (without auth headers) and is processed by `paymentController.handleWebhook`.
3. The controller forwards the body payload to `paymentService.handleWebhook`.
4. The service:
   - Sorts the payload keys alphabetically (except `hash`).
   - Concatenates the values and hashes the string using HMAC-SHA512 with `ABA_PAYWAY_API_KEY` to verify signature integrity.
   - Looks up the payment and order database rows via `transaction_Id` (with fallback to `orderId`).
   - Sets the payment and order statuses to `Paid` / `Completed` (on status `'0'`) or fails gracefully.
   - Creates a user notification record in the database.
   - Computes a list of purchased products and dispatches a Markdown message to the Telegram order alert group in the background.
5. Returns a JSON success status back to PayWay.

---

## How to Test / Verification

Run the local development server (`npm run dev`) and test with the following `curl` calls:

### 1. Initiate Checkout (Requires Bearer token)
```bash
curl -X POST http://localhost:3000/api/payments/initiate \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"orderId": 4, "phone": "098765432"}'
```

### 2. Simulate Webhook Pushback (Public endpoint)
```bash
curl -X POST http://localhost:3000/api/payments/webhook \
  -H "Content-Type: application/json" \
  -d '{
    "tran_id": "YOUR_TRANSACTION_ID",
    "status": "0",
    "apv": "123456",
    "apipayway_ref": "PAYWAY123456789",
    "amount": "150.00",
    "datetime": "2026-06-18 12:34:56",
    "payment_type": "abapay",
    "hash": "CALCULATED_HMAC_SHA512_BASE64_SIGNATURE"
  }'
```

### 3. Automated Script Run
You can execute the automated test runner which sets up test orders, initiates a payment session, computes signature hashes, triggers mock callbacks, and verifies DB & Telegram integrations in a single execution flow:
```bash
node scratch/test_payments.js
```
