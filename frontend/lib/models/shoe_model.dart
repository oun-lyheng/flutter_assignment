class ShoeModel {
  final String id;
  final String name;
  final String brand;
  final double price;
  final double rating;
  final int reviews;
  final String imagePath;
  final String category;
  final List<String> colors;
  final List<String> sizes;
  final String description;
  final List<String> gallery;
  bool isFavourite;
  int quantity;

  ShoeModel({
    required this.id,
    required this.name,
    required this.brand,
    required this.price,
    required this.rating,
    required this.reviews,
    required this.imagePath,
    required this.category,
    required this.colors,
    required this.sizes,
    required this.description,
    this.gallery = const [],
    this.isFavourite = false,
    this.quantity = 1,
  });

  factory ShoeModel.fromJson(Map<String, dynamic> json) {
    // Determine category name.
    String catName = '';
    if (json['Category'] != null) {
      catName = json['Category']['name'] ?? '';
    } else if (json['category'] != null) {
      if (json['category'] is Map) {
        catName = json['category']['name'] ?? '';
      } else {
        catName = json['category'].toString();
      }
    }

    // Parse colors: comma-separated string to List<String>
    List<String> parsedColors = [];
    if (json['colors'] != null && json['colors'].toString().isNotEmpty) {
      parsedColors = json['colors'].toString().split(',').map((c) => c.trim()).toList();
    }

    // Parse sizes: comma-separated string to List<String>
    List<String> parsedSizes = [];
    if (json['sizes'] != null && json['sizes'].toString().isNotEmpty) {
      parsedSizes = json['sizes'].toString().split(',').map((s) => s.trim()).toList();
    }

    // Parse gallery images from eager loaded ProductImages
    List<String> parsedGallery = [];
    if (json['ProductImages'] != null && json['ProductImages'] is List) {
      parsedGallery = (json['ProductImages'] as List)
          .map((img) => img['imageUrl'].toString())
          .toList();
    }

    // Double check ratings and reviews types safely
    double parsedRating = 4.5;
    if (json['rating'] != null) {
      parsedRating = double.tryParse(json['rating'].toString()) ?? 4.5;
    }

    int parsedReviews = 0;
    if (json['reviews'] != null) {
      parsedReviews = int.tryParse(json['reviews'].toString()) ?? 0;
    }

    double parsedPrice = 0.0;
    if (json['price'] != null) {
      parsedPrice = double.tryParse(json['price'].toString()) ?? 0.0;
    }

    return ShoeModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      brand: json['brand'] ?? '',
      price: parsedPrice,
      rating: parsedRating,
      reviews: parsedReviews,
      imagePath: json['imageUrl'] ?? '',
      category: catName,
      colors: parsedColors.isEmpty ? ['#FFFFFF'] : parsedColors,
      sizes: parsedSizes.isEmpty ? ['US 7'] : parsedSizes,
      description: json['description'] ?? '',
      gallery: parsedGallery,
      isFavourite: json['isFavourite'] == true,
      quantity: json['quantity'] != null ? int.tryParse(json['quantity'].toString()) ?? 1 : 1,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'brand': brand,
      'price': price,
      'rating': rating,
      'reviews': reviews,
      'imageUrl': imagePath,
      'colors': colors.join(','),
      'sizes': sizes.join(','),
      'description': description,
    };
  }
}
