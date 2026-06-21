# Flutter Frontend Integration & Architecture Guide

This developer guide describes the architectural design, folder structure, external packages, and data-flow lifecycle of the Nike Shop Flutter client application. It serves as a study guide for presentations, explaining how the mobile client connects to the Express + MySQL backend.

---

## 1. External Packages (Dependencies Used)

We added three key packages in [pubspec.yaml](../pubspec.yaml) to handle fetching, session management, and state propagation:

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
├── main.dart                      # App bootstrap, initializes global State Providers
│
├── models/                        # Data entities / JSON deserialization classes
│   ├── cart_item_model.dart       # Cart item references and sizes/colors
│   ├── category_model.dart        # Product categories
│   ├── notification_model.dart    # System notifications
│   ├── order_model.dart           # Orders and items details
│   └── shoe_model.dart            # Products schema (shoes)
│
├── services/                      # Services & Data Drivers
│   ├── api_service.dart           # HTTP API client wrapper (JWT handling)
│   └── database_helper.dart       # Local SQLite wishlist storage
│
├── providers/                     # State Managers (stores business logic and notifies UI)
│   ├── address_provider.dart      # Manages user addresses & Nominatim maps
│   ├── auth_provider.dart         # Manages manual/Google logins, profile edits
│   ├── cart_provider.dart         # Manages shopping cart and checkouts
│   ├── notification_provider.dart # Manages user notification feed
│   ├── order_provider.dart        # Manages transaction logs and payment processing
│   ├── product_provider.dart      # Manages product listings & filters
│   └── wishlist_provider.dart     # Manages favorites cache (remote + SQLite)
│
├── screen/                        # UI screens listening to Providers
│   ├── onboarding_screen.dart     # Welcome onboarding carousel
│   ├── splash_screen.dart         # Auto-login loader
│   ├── sign_in_screen.dart        # Login inputs
│   ├── sign_up_screen.dart        # User registration form
│   ├── forgot_password_screen.dart# Forgot password OTP requester
│   ├── reset_code_verification_screen.dart # Password reset verification code entry
│   ├── new_password_screen.dart   # Password reset new credential entry
│   ├── otp_verification_screen.dart # Initial registration OTP verification
│   ├── home_screen.dart           # Shoe catalog display feeds
│   ├── search_screen.dart         # Search bar screen
│   ├── detail_screen.dart         # Product detail gallery, colors, sizes
│   ├── favourite_screen.dart      # Wishlist display screen
│   ├── my_cart_screen.dart        # Shopping cart item editor
│   ├── address_screen.dart        # Address catalog screen
│   ├── map_picker_screen.dart     # OpenStreetMap drag-select interface
│   ├── notification_screen.dart   # System notification list
│   ├── order_history_screen.dart  # Previous purchases logs
│   ├── settings_screen.dart       # App toggles and sign-out dialogs
│   ├── profile_screen.dart        # Profile editor details and user removal
│   ├── help_support_screen.dart   # FAQs and user guidelines support page
│   ├── privacy_policy_screen.dart # Official user terms and policy page
│   ├── checkout_webview_screen.dart # ABA payment redirection webview
│   ├── aba_payment_sheet.dart     # Custom payment option bottom drawer
│   └── admin_product_screen.dart  # Admin CRUD product panel
│
├── widgets/                       # Reusable custom UI components
│   └── bottom_nav_bar.dart        # Persistent bottom navigation widget
│
└── utils/                         # Assets & Style helpers
    └── app_colors.dart            # Global theme palette dictionary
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

1. **User Action**: The user clicks "Add to Cart" on [detail_screen.dart](../lib/screen/detail_screen.dart).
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
