# User Delivery Addresses & Map Location Picker Feature

## Feature Goal
This feature allows users of the Nike E-Commerce Shoe Shopping mobile application to manage their delivery addresses. It integrates a map picker based on OpenStreetMap (`flutter_map`) to let users select their coordinates on a real map and reverse-geocode those coordinates into an address line.

---

## Files Created/Modified

### Backend (MySQL & Express):
- **Model**: [address.js](../src/models/address.js) [NEW]
- **Migration**: [20260618000000-create-addresses.js](../src/migrations/20260618000000-create-addresses.js) [NEW]
- **Routes**: [address.routes.js](../src/features/address/address.routes.js) [NEW]
- **Controller**: [address.controller.js](../src/features/address/address.controller.js) [NEW]
- **Service**: [address.service.js](../src/features/address/address.service.js) [NEW]
- **Server Core**: [server.js](../server.js) (registers `/api/addresses` router)

### Frontend (Flutter):
- **Dependencies**: [pubspec.yaml](../../frontend/pubspec.yaml) (adds `flutter_map` and `latlong2` dependencies)
- **App Entry**: [main.dart](../../frontend/lib/main.dart) (registers `AddressProvider` globally)
- **State Provider**: [address_provider.dart](../../frontend/lib/providers/address_provider.dart) [NEW] (standard address model and fetching logic)
- **UI Screen**: [address_screen.dart](../../frontend/lib/screen/address_screen.dart) [NEW] (lists saved user addresses and triggers add address dialog)
- **UI Map Component**: [map_picker_screen.dart](../../frontend/lib/screen/map_picker_screen.dart) [NEW] (interactive map coordinates visual selection and Nominatim OSM reverse-geocoder)
- **UI Menu**: [profile_screen.dart](../../frontend/lib/screen/profile_screen.dart) (links "Addresses" menu item to `AddressScreen`)

---

## Database Schema (`addresses` Table)

| Column Name | Type | Constraints | Description |
|---|---|---|---|
| **id** | INT | Primary Key, Auto Increment | Unique address identifier |
| **userId** | INT | Foreign Key -> `users.id` | The owner of this address |
| **title** | VARCHAR(50) | Default: 'Home', Not Null | E.g. Home, Work, Office |
| **addressLine** | TEXT | Not Null | Formatted reverse-geocoded address string |
| **latitude** | DECIMAL(10, 8) | Not Null | Geocoded latitude coordinate |
| **longitude** | DECIMAL(11, 8) | Not Null | Geocoded longitude coordinate |
| **isDefault** | BOOLEAN | Default: false, Not Null | True if selected as default shipping address |
| **createdAt** | DATE | Not Null | Timestamp |
| **updatedAt** | DATE | Not Null | Timestamp |

---

## Technical Flow (Step-by-Step)

### A. List Saved Addresses
1. The Flutter client navigates to the Addresses page.
2. In `initState()`, the client calls `AddressProvider.fetchAddresses()` which triggers a `GET /api/addresses` API request.
3. The server checks authorization, queries MySQL, orders addresses by `isDefault` desc, and returns the address list.
4. The client displays each address label, address line string, coordinates, and indicators.

### B. Add Location via Interactive Map
1. In the Address dialog, the user clicks **Select Location on Map**, pushing the `MapPickerScreen`.
2. The user moves/drags the OpenStreetMap map view to place the coordinates under the screen's center pin.
3. On drag release, the client triggers a reverse-geocoding API call to OpenStreetMap's free Nominatim reverse API:
   `https://nominatim.openstreetmap.org/reverse?format=json&lat={lat}&lon={lon}`
4. The client shows the text address result on the bottom card.
5. The user clicks **Confirm Location**, popping back to the dialog and autofilling coordinates/address text.
6. The user clicks **Save**, executing a `POST /api/addresses` API request with the body details.
7. The server saves the record to database, automatically making the first address default, and returns success response.

---

## How to Test / Verification

### Backend Endpoint Verification

Use cURL to test CRUD endpoints:

#### 1. Fetch Addresses
```bash
curl -X GET http://127.0.0.1:3000/api/addresses \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

#### 2. Create Address
```bash
curl -X POST http://127.0.0.1:3000/api/addresses \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Work",
    "addressLine": "Canadia Tower, Phnom Penh, Cambodia",
    "latitude": 11.5714,
    "longitude": 104.9208,
    "isDefault": true
  }'
```

#### 3. Toggle Default Address
```bash
curl -X PATCH http://127.0.0.1:3000/api/addresses/ADDRESS_ID/default \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```

#### 4. Delete Address
```bash
curl -X DELETE http://127.0.0.1:3000/api/addresses/ADDRESS_ID \
  -H "Authorization: Bearer YOUR_ACCESS_TOKEN"
```
