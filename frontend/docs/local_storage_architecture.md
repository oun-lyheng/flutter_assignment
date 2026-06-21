# Local Storage Architecture: Shared Preferences vs. SQLite

This document explains our mobile local storage design choices, comparing **Shared Preferences** and **SQLite** (`sqflite`), and detailing why we migrated structured data (like the user wishlist) to a dedicated SQLite database.

---

## 📊 Quick Comparison Matrix

| Criteria | Shared Preferences | SQLite (`sqflite`) |
| :--- | :--- | :--- |
| **Data Model** | Key-Value pairs (primitive types only). | Relational database (tables, rows, relations). |
| **Ideal Use Case** | Session tokens, flags, user configurations. | Structured lists, products, transaction logs. |
| **Read Operations** | Synchronous (fully cached in memory). | Asynchronous (disk-based SQL queries). |
| **Write Cost** | Heavy (serializes and overwrites entire file). | Lightweight (appends/modifies target rows directly). |
| **Filtering/Sorting** | In-memory manually in Dart. | In-database via standard SQL statements. |

---

## 🛠️ Detailed Breakdown

### 1. Shared Preferences (Key-Value)
Shared Preferences maps to platform-native key-value registries: Android's `SharedPreferences` and iOS's `NSUserDefaults`. 

> [!TIP]
> **Best for simple configurations and settings.** 

#### 📂 Usage in our Project:
* **Session & Auth Management**: Implemented in [api_service.dart](../lib/services/api_service.dart) to securely persist short-lived JWT strings (`accessToken` and `refreshToken`) and cache user details for session persistence.
* **App Preferences**: Used in screens like [settings_screen.dart](../lib/screen/settings_screen.dart), [notification_screen.dart](../lib/screen/notification_screen.dart), and [payment_methods_screen.dart](../lib/screen/payment_methods_screen.dart) to store push notification parameters and local configuration toggles.

* **Limitations**: Storing a wishlist here requires serializing lists of custom objects into raw JSON strings:
  ```dart
  prefs.setString('wishlist', jsonEncode(wishlistItems));
  ```
  Every time a user adds or removes a single shoe, the entire wishlist must be deserialized, modified, re-serialized, and written back to disk, causing performance drops on larger lists.

---

### 2. SQLite (Relational Database)
SQLite is a serverless, embedded relational database engine. We use the `sqflite` package to host the local database.

> [!IMPORTANT]
> **Best for structured databases.** 

#### 📂 Usage in our Project:
* **Database Driver**: Created in [database_helper.dart](../lib/services/database_helper.dart) to set up the SQLite database file (`nike_shop.db`), initialize the `wishlist` table structure, and handle transactional CRUD queries.
* **State Controller Integration**: Integrated into [wishlist_provider.dart](../lib/providers/wishlist_provider.dart) to load cached items instantly for rendering and perform synchronous local updates when toggling favorites.
* **Session Cleanup**: Triggers in [settings_screen.dart](../lib/screen/settings_screen.dart) during the logout sequence to clear the SQLite cache.

* **Row-Level Operations**: Add, update, or remove a single item directly without modifying other rows:
  ```sql
  DELETE FROM wishlist WHERE id = ?
  ```
* **Performance**: Items stay on disk rather than bloating memory (RAM) and are only read when the user loads the screen.
* **SQL Querying Capability**: We can perform advanced searches, sorting (by brand, price), and selections natively inside SQL rather than writing custom filtering loops in Dart.

---

## 🎓 Academic Compliance (Assignment Value)
For mobile application projects, utilizing **SQLite** satisfies core database design and local storage criteria:
1. Demonstrates proficiency in writing SQL scripts and relational schema definitions.
2. Models structured records rather than flat string blobs.
3. Implements local database transactions and migrations.
