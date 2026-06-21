import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/shoe_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('nike_shop.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final pathString = join(dbPath, filePath);

    return await openDatabase(
      pathString,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE wishlist (
        id TEXT PRIMARY KEY,
        name TEXT,
        brand TEXT,
        price REAL,
        rating REAL,
        reviews INTEGER,
        imageUrl TEXT,
        category TEXT,
        colors TEXT,
        sizes TEXT,
        description TEXT,
        gallery TEXT,
        jsonData TEXT
      )
    ''');
  }

  // Insert or Update a shoe in local wishlist
  Future<void> insertWishlistItem(ShoeModel shoe) async {
    final db = await instance.database;

    // We serialize the full JSON representation to rebuild perfectly on fetch
    final Map<String, dynamic> shoeJson = {
      'id': shoe.id,
      'name': shoe.name,
      'brand': shoe.brand,
      'price': shoe.price,
      'rating': shoe.rating,
      'reviews': shoe.reviews,
      'imageUrl': shoe.imagePath,
      'category': shoe.category,
      'colors': shoe.colors.join(','),
      'sizes': shoe.sizes.join(','),
      'description': shoe.description,
      'ProductImages': shoe.gallery.map((g) => {'imageUrl': g}).toList(),
      'isFavourite': true,
      'quantity': shoe.quantity,
    };

    await db.insert(
      'wishlist',
      {
        'id': shoe.id,
        'name': shoe.name,
        'brand': shoe.brand,
        'price': shoe.price,
        'rating': shoe.rating,
        'reviews': shoe.reviews,
        'imageUrl': shoe.imagePath,
        'category': shoe.category,
        'colors': shoe.colors.join(','),
        'sizes': shoe.sizes.join(','),
        'description': shoe.description,
        'gallery': shoe.gallery.join(','),
        'jsonData': jsonEncode(shoeJson),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Remove a shoe from local wishlist
  Future<void> removeWishlistItem(String id) async {
    final db = await instance.database;
    await db.delete(
      'wishlist',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // Get all wishlist items
  Future<List<ShoeModel>> getWishlist() async {
    final db = await instance.database;
    final maps = await db.query('wishlist');

    if (maps.isEmpty) return [];

    return maps.map((map) {
      final jsonStr = map['jsonData'] as String?;
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
        return ShoeModel.fromJson(decoded);
      } else {
        // Fallback reconstruction
        return ShoeModel(
          id: map['id'] as String? ?? '',
          name: map['name'] as String? ?? '',
          brand: map['brand'] as String? ?? '',
          price: (map['price'] as num?)?.toDouble() ?? 0.0,
          rating: (map['rating'] as num?)?.toDouble() ?? 4.5,
          reviews: map['reviews'] as int? ?? 0,
          imagePath: map['imageUrl'] as String? ?? '',
          category: map['category'] as String? ?? '',
          colors: (map['colors'] as String? ?? '').split(','),
          sizes: (map['sizes'] as String? ?? '').split(','),
          description: map['description'] as String? ?? '',
          gallery: (map['gallery'] as String? ?? '').isEmpty
              ? []
              : (map['gallery'] as String).split(','),
          isFavourite: true,
        );
      }
    }).toList();
  }

  // Replace entire local cache with fresh remote wishlist
  Future<void> saveWishlist(List<ShoeModel> wishlist) async {
    final db = await instance.database;

    // Use a transaction to perform batch inserts atomically
    await db.transaction((txn) async {
      await txn.delete('wishlist');
      for (final shoe in wishlist) {
        final Map<String, dynamic> shoeJson = {
          'id': shoe.id,
          'name': shoe.name,
          'brand': shoe.brand,
          'price': shoe.price,
          'rating': shoe.rating,
          'reviews': shoe.reviews,
          'imageUrl': shoe.imagePath,
          'category': shoe.category,
          'colors': shoe.colors.join(','),
          'sizes': shoe.sizes.join(','),
          'description': shoe.description,
          'ProductImages': shoe.gallery.map((g) => {'imageUrl': g}).toList(),
          'isFavourite': true,
          'quantity': shoe.quantity,
        };

        await txn.insert(
          'wishlist',
          {
            'id': shoe.id,
            'name': shoe.name,
            'brand': shoe.brand,
            'price': shoe.price,
            'rating': shoe.rating,
            'reviews': shoe.reviews,
            'imageUrl': shoe.imagePath,
            'category': shoe.category,
            'colors': shoe.colors.join(','),
            'sizes': shoe.sizes.join(','),
            'description': shoe.description,
            'gallery': shoe.gallery.join(','),
            'jsonData': jsonEncode(shoeJson),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  // Clear local cache completely
  Future<void> clearWishlist() async {
    final db = await instance.database;
    await db.delete('wishlist');
  }
}
