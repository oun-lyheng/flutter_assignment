# Flutter Frontend Integration & Architecture Guide

This developer guide describes the architectural design, folder structure, external packages, and data-flow lifecycle of the Nike Shop Flutter client application. It serves as a study guide for presentations, explaining how the mobile client connects to the Express + MySQL backend.

---

## 1. External Packages (Dependencies Used)

We added three key packages in [pubspec.yaml](file:///d:/Related%20to%20Lesson/Related%20To%20Major%20Lessons/Year%203%20Semester%202/flutter_major/e-commerce_app/frontend/pubspec.yaml) to handle fetching, session management, and state propagation:

| Package | Purpose / JavaScript Equivalent | Description |
| :--- | :--- | :--- |
| **`http`** | **Axios / Fetch API** | Responsible for making direct asynchronous HTTP requests (`GET`, `POST`, `PATCH`, `DELETE`) to the backend server. |
| **`provider`** | **Zustand / Redux / Context** | Manages application state. It holds retrieved data in memory and triggers automatic UI redraws when state changes. |
| **`shared_preferences`** | **LocalStorage** | Persists small data blocks (like JWT access tokens, refresh tokens, and basic user profiles) inside the device memory across app restarts. |

---

## 2. Directory Structure Map (`frontend/lib/`)

The application is structured following clean coding principles, separating data layers, business logic, and UI screens:

```text
frontend/lib/
│
├── main.dart                  # App bootstrap, initializes global State Providers
│
├── models/                    # Data entities / JSON deserialization classes
│   ├── category_model.dart    # Category data schema
│   ├── shoe_model.dart        # Product (shoe model) data schema
│   ├── cart_item_model.dart   # Cart rows with nested Shoe references
│   ├── notification_model.dart# System alerts ( Cambodians formatted dates)
│   └── order_model.dart       # Order history, items list, and payments schemas
│
├── services/                  # Raw communication services
│   └── api_service.dart       # HTTP client (attaches tokens, intercepts 401s to refresh)
│
├── providers/                 # State Managers (stores business logic and notifies UI)
│   ├── auth_provider.dart     # Manages logins, OTP activations, profile edits
│   ├── product_provider.dart  # Manages product catalogs, category tabs, and filters
│   ├── cart_provider.dart     # Manages cart items and checkouts
│   ├── wishlist_provider.dart # Manages idempotent favorites toggles
│   ├── notification_provider.dart# Manages alerts feeds
│   └── order_provider.dart    # Manages history list and payment gateway simulations
│
├── screen/                    # UI screens listening to Providers
│   ├── splash_screen.dart     # Auto-login checking screen
│   ├── sign_in_screen.dart    # Login form (redirects unverified users to OTP)
│   ├── sign_up_screen.dart    # Registration form
│   ├── otp_verification_screen.dart# OTP code verification entry
│   ├── home_screen.dart       # Product grid feeds, category tab lists
│   ├── detail_screen.dart     # Product swipe gallery carousel, size/color selectors
│   ├── my_cart_screen.dart    # Cart editor list, checkout triggers, ABA PayWay sim
│   ├── favourite_screen.dart  # Favorites dashboard
│   ├── search_screen.dart     # Query search inputs
│   └── notification_screen.dart# Alerts feed list
│
└── utils/
    └── app_colors.dart        # Theme colors dictionary
```

---

## 3. Data Flow Architecture (How Data is Fetched)

To decouple the UI from raw network logic, we use a **3-Tier Architecture**:

```mermaid
graph TD
    UI[1. UI Layer / Screen] -->|Dispatch Actions| Provider[2. Provider / Store]
    Provider -->|Perform Call| Service[3. Service Layer / ApiService]
    Service -->|HTTP Request| API[4. Backend Express API]
    API -->|HTTP JSON Response| Service
    Service -->|Returns response/data| Provider
    Provider -->|notifyListeners| UI
```

### Step-by-Step Request Lifecycle Example: Adding to Cart

1. **User Action**: The user clicks "Add to Cart" on [detail_screen.dart](file:///d:/Related%20to%20Lesson/Related%20To%20Major%20Lessons/Year%203%20Semester%202/flutter_major/e-commerce_app/frontend/lib/screen/detail_screen.dart).
2. **Page dispatches action**:
   ```dart
   final cartProvider = Provider.of<CartProvider>(context, listen: false);
   await cartProvider.addToCart(productId: '1', quantity: 1, color: '#0057FF', size: 'US 8');
   ```
3. **Provider handles state**:
   `CartProvider` sets a loading state (`_isLoading = true; notifyListeners();`), then invokes the service layer method:
   ```dart
   final response = await _apiService.post('/api/cart', { ...payload });
   ```
4. **Service executes HTTP Call**:
   `ApiService` resolves the URI target, reads the stored JWT access token from `SharedPreferences`, appends the header `Authorization: Bearer <token>`, and makes the POST call using the `http` package.
5. **Back & Forth**:
   * The backend adds the row in the MySQL database and responds with a `200 OK` JSON payload.
   * `ApiService` receives the payload. (If it gets a `401 Unauthorized`, it automatically calls `/refresh` to get a new token first, then retries).
6. **State propagates & UI updates**:
   * `CartProvider` parses the new list of cart items, saves it in memory, sets `_isLoading = false`.
   * It calls `notifyListeners()`.
   * Any widget listening to the cart (like the shopping bag icon dot badge on the Home Screen) updates automatically to reflect the changes!
