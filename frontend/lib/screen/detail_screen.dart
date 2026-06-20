import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/app_colors.dart';
import '../models/shoe_model.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import '../providers/product_provider.dart';
import '../services/api_service.dart';

class DetailScreen extends StatefulWidget {
  final ShoeModel shoe;

  const DetailScreen({Key? key, required this.shoe}) : super(key: key);

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen>
    with SingleTickerProviderStateMixin {
  int _selectedSize = 0;
  int _selectedColor = 0;
  int _quantity = 1;
  late AnimationController _animController;
  late Animation<double> _slideAnim;
  bool _isLocalLoading = true;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _slideAnim = Tween<double>(begin: 100, end: 0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOut),
    );
    _animController.forward();

    _loadProductDetails();
  }

  void _loadProductDetails() async {
    final productProvider = Provider.of<ProductProvider>(context, listen: false);
    await productProvider.fetchProductById(widget.shoe.id);
    if (mounted) {
      setState(() {
        _isLocalLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Color _parseHexColor(String hex) {
    try {
      String cleanHex = hex.replaceAll('#', '');
      if (cleanHex.length == 6) {
        cleanHex = 'FF$cleanHex';
      }
      return Color(int.parse(cleanHex, radix: 16));
    } catch (_) {
      return Colors.black;
    }
  }

  String _getImageUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${ApiService().baseUrl}$path';
  }

  void _addToCart(ShoeModel shoe) async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final color = shoe.colors.isNotEmpty ? shoe.colors[_selectedColor] : '#FFFFFF';
    final size = shoe.sizes.isNotEmpty ? shoe.sizes[_selectedSize] : 'US 7';

    final success = await cartProvider.addToCart(
      productId: shoe.id,
      quantity: _quantity,
      color: color,
      size: size,
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Added to cart successfully!'),
            backgroundColor: AppColors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(cartProvider.errorMessage ?? 'Could not add item to cart'),
            backgroundColor: AppColors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = Provider.of<ProductProvider>(context);
    final wishlistProvider = Provider.of<WishlistProvider>(context);
    
    // Fallback to widget shoe if detailed load isn't complete yet
    final shoe = productProvider.selectedProduct ?? widget.shoe;
    final isFav = wishlistProvider.isProductFavorite(shoe.id);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: _isLocalLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                CustomScrollView(
                  slivers: [
                    _buildSliverAppBar(shoe, isFav, wishlistProvider),
                    SliverToBoxAdapter(
                      child: AnimatedBuilder(
                        animation: _slideAnim,
                        builder: (context, child) => Transform.translate(
                          offset: Offset(0, _slideAnim.value),
                          child: child,
                        ),
                        child: _buildDetails(shoe),
                      ),
                    ),
                  ],
                ),
                _buildBottomBar(shoe),
              ],
            ),
    );
  }

  Widget _buildSliverAppBar(ShoeModel shoe, bool isFav, WishlistProvider wishlistProvider) {
    final List<String> images = [
      if (shoe.imagePath.isNotEmpty) shoe.imagePath,
      ...shoe.gallery,
    ];

    return SliverAppBar(
      expandedHeight: 320,
      floating: false,
      pinned: true,
      backgroundColor: AppColors.cardBg,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.secondary, size: 18),
        ),
      ),
      actions: [
        GestureDetector(
          onTap: () async {
            final wasAdded = !isFav; // we know the current state before toggling
            final success = await wishlistProvider.toggleFavorite(shoe);
            if (success && context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Row(
                    children: [
                      Icon(
                        wasAdded ? Icons.favorite : Icons.favorite_border,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        wasAdded ? 'Added to wishlist!' : 'Removed from wishlist',
                      ),
                    ],
                  ),
                  backgroundColor: wasAdded ? AppColors.primary : AppColors.grey,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  duration: const Duration(seconds: 2),
                ),
              );
            }
          },
          child: Container(
            margin: const EdgeInsets.all(8),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? AppColors.red : AppColors.grey,
              size: 20,
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: AppColors.cardBg,
          child: Stack(
            children: [
              Positioned(
                right: -30,
                top: 60,
                child: Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              images.isNotEmpty
                  ? PageView.builder(
                      itemCount: images.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Image.network(
                            _getImageUrl(images[index]),
                            fit: BoxFit.contain,
                            errorBuilder: (c, e, s) => Center(
                              child: Icon(
                                Icons.sports_basketball,
                                size: 120,
                                color: AppColors.primary.withOpacity(0.25),
                              ),
                            ),
                          ),
                        );
                      },
                    )
                  : Center(
                      child: Icon(
                        Icons.sports_basketball,
                        size: 160,
                        color: AppColors.primary.withOpacity(0.25),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetails(ShoeModel shoe) {
    return Container(
      margin: const EdgeInsets.only(top: 0),
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        shoe.category,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      shoe.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '\$${shoe.price.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.star_rounded,
                  color: Colors.amber, size: 18),
              const SizedBox(width: 4),
              Text(
                shoe.rating.toString(),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.secondary,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '(${shoe.reviews} reviews)',
                style: TextStyle(color: AppColors.grey, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Select Color',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 12),
          shoe.colors.isNotEmpty
              ? Row(
                  children: List.generate(
                    shoe.colors.length,
                    (index) => GestureDetector(
                      onTap: () => setState(() => _selectedColor = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(right: 10),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _parseHexColor(shoe.colors[index]),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedColor == index
                                ? AppColors.primary
                                : Colors.transparent,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _parseHexColor(shoe.colors[index]).withOpacity(0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(2),
                        child: _selectedColor == index
                            ? const Icon(Icons.check,
                                color: AppColors.white, size: 16)
                            : null,
                      ),
                    ),
                  ),
                )
              : Text('No colors available', style: TextStyle(color: AppColors.grey)),
          const SizedBox(height: 24),
          const Text(
            'Select Size',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 12),
          shoe.sizes.isNotEmpty
              ? Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: List.generate(
                    shoe.sizes.length,
                    (index) {
                      final isSelected = _selectedSize == index;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedSize = index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 65,
                          height: 50,
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : AppColors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.lightGrey,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary.withOpacity(0.3),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    )
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: Text(
                              shoe.sizes[index],
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.white
                                    : AppColors.secondary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                )
              : Text('No sizes available', style: TextStyle(color: AppColors.grey)),
          const SizedBox(height: 24),
          const Text(
            'Description',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            shoe.description,
            style: TextStyle(
              color: AppColors.grey,
              fontSize: 14,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildBottomBar(ShoeModel shoe) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        decoration: BoxDecoration(
          color: AppColors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.lightGrey),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (_quantity > 1) {
                        setState(() => _quantity--);
                      }
                    },
                    child: const Icon(Icons.remove, size: 20, color: AppColors.secondary),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '$_quantity',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.secondary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() => _quantity++);
                    },
                    child: const Icon(Icons.add, size: 20, color: AppColors.secondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _addToCart(shoe),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Add to Cart',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}