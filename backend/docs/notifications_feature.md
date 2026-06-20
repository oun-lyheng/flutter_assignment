# User Notifications Feature

## Feature Goal
This feature implements the backend notification center feed for the Nike Shoe shopping mobile application (Flutter). It supports the **Notification Screen** which updates dynamically when users place orders and complete payments.

---

## Files Created/Modified

- **Services**: [notifications.service.js](../src/features/notifications/notifications.service.js)
- **Controllers**: [notifications.controller.js](../src/features/notifications/notifications.controller.js)
- **Routes**: [notifications.routes.js](../src/features/notifications/notifications.routes.js)
- **Models**: [notification.js](../src/models/notification.js)
- **Server Core**: [server.js](../server.js)

---

## Technical Flow (Step-by-Step)

### A. List Notifications
1. Flutter client sends a request to `GET /api/notifications`.
2. Router verifies authorization via the `protect` middleware.
3. Request is routed to `notificationsController.getNotifications` wrapped in `catchAsync`.
4. Controller fetches the user's notifications by calling `notificationsService.getNotifications(userId)`.
5. Service queries the `notifications` table, ordering by creation date (`DESC`) to return the latest news first.
6. Returns a list of notifications containing friendly times (Asia/Phnom_Penh timezone) and color/icon strings.

### B. Trigger Notifications (Internal)
1. System actions (such as placing an order or paying for an item) invoke `notificationsService.createNotification(userId, title, message, icon, color)`.
2. The service saves a new row with the current timestamp formatted in Cambodia local time.

---

## How to Test / Verification

Start the backend (`npm run dev`) and fetch the feed:

### 1. View Notifications Feed
```bash
curl -X GET http://localhost:3000/api/notifications \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```
*Expected Response:* A list of notification objects, e.g.:
```json
{
  "status": "success",
  "data": [
    {
      "id": 1,
      "userId": 5,
      "title": "Payment Successful",
      "message": "Thank you! Payment of $230.00 for Order #1 was confirmed.",
      "time": "Jun 13, 2026, 9:08 PM",
      "icon": "payment",
      "color": "#2E7D32"
    }
  ]
}
```
