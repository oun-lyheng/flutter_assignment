import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/shoe_model.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';

class AdminProductScreen extends StatefulWidget {
  const AdminProductScreen({Key? key}) : super(key: key);

  @override
  State<AdminProductScreen> createState() => _AdminProductScreenState();
}

class _AdminProductScreenState extends State<AdminProductScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiService _apiService = ApiService();

  List<dynamic> _categories = [];
  List<ShoeModel> _products = [];
  bool _isLoadingCategories = false;
  bool _isLoadingProducts = false;

  // Pagination
  int _currentPage = 1;
  int _totalPages = 1;
  int _totalItems = 0;
  static const int _pageSize = 10;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchCategories();
    _fetchProducts();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchCategories() async {
    setState(() => _isLoadingCategories = true);
    try {
      final response = await _apiService.get('/api/categories', requireAuth: false);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          setState(() {
            _categories = body['data'] ?? [];
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    } finally {
      setState(() => _isLoadingCategories = false);
    }
  }

  Future<void> _fetchProducts({int page = 1}) async {
    setState(() => _isLoadingProducts = true);
    try {
      final response = await _apiService.get('/api/products?limit=$_pageSize&page=$page', requireAuth: false);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final data = body['data'];
          final List<dynamic> productsData = data['products'] ?? [];
          setState(() {
            _products = productsData.map((json) => ShoeModel.fromJson(json)).toList();
            _currentPage = data['currentPage'] ?? 1;
            _totalPages = data['totalPages'] ?? 1;
            _totalItems = data['totalItems'] ?? 0;
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
    } finally {
      setState(() => _isLoadingProducts = false);
    }
  }

  String _getImageUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${_apiService.baseUrl}$path';
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.secondary),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.grey,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          tabs: const [
            Tab(text: 'Products', icon: Icon(Icons.sports_basketball_rounded)),
            Tab(text: 'Categories', icon: Icon(Icons.grid_view_rounded)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProductsTab(),
          _buildCategoriesTab(),
        ],
      ),
    );
  }

  Future<void> _editCategory(Map<String, dynamic> cat) async {
    final success = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddCategoryScreen(categoryToEdit: cat),
      ),
    );
    if (success == true) {
      _fetchCategories();
    }
  }

  Future<void> _deleteCategoryDialog(int id, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Category', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete category "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      _deleteCategory(id);
    }
  }

  Future<void> _deleteCategory(int id) async {
    try {
      final response = await _apiService.delete('/api/categories/$id');
      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Category deleted successfully!'),
              backgroundColor: AppColors.green,
            ),
          );
          _fetchCategories();
        }
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['message'] ?? 'Failed to delete category');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: AppColors.red,
          ),
        );
      }
    }
  }

  Widget _buildCategoriesTab() {
    if (_isLoadingCategories) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: _fetchCategories,
        child: _categories.isEmpty
            ? const Center(child: Text('No categories found. Click + to add.'))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  final cat = _categories[index];
                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: cat['iconUrl'] != null && cat['iconUrl'].toString().isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  _getImageUrl(cat['iconUrl']),
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) => const Icon(
                                    Icons.category_rounded,
                                    color: AppColors.primary,
                                    size: 24,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.category_rounded,
                                color: AppColors.primary,
                                size: 24,
                              ),
                      ),
                      title: Text(
                        cat['name'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
                      ),
                      subtitle: Text('ID: ${cat['id']}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 22),
                            onPressed: () => _editCategory(cat),
                            tooltip: 'Edit Category',
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red, size: 22),
                            onPressed: () => _deleteCategoryDialog(cat['id'], cat['name']),
                            tooltip: 'Delete Category',
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final success = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const AddCategoryScreen(),
            ),
          );
          if (success == true) {
            _fetchCategories();
          }
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Future<void> _deleteProductDialog(ShoeModel shoe) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Product', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to delete "${shoe.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      _deleteProduct(shoe.id);
    }
  }

  Future<void> _deleteProduct(String id) async {
    try {
      final response = await _apiService.delete('/api/products/$id');
      if (response.statusCode == 200) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product deleted successfully!'), backgroundColor: AppColors.green),
          );
          _fetchProducts(page: _currentPage);
        }
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['message'] ?? 'Failed to delete product');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: AppColors.red,
          ),
        );
      }
    }
  }

  Widget _buildProductsTab() {
    if (_isLoadingProducts) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: RefreshIndicator(
        onRefresh: () => _fetchProducts(page: 1),
        child: Column(
          children: [
            // Header: total count
            if (_totalItems > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    Text(
                      '$_totalItems Product${_totalItems != 1 ? 's' : ''} Total',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.grey,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Page $_currentPage of $_totalPages',
                      style: const TextStyle(fontSize: 12, color: AppColors.grey),
                    ),
                  ],
                ),
              ),

            // Product list
            Expanded(
              child: _products.isEmpty
                  ? const Center(child: Text('No products found. Click + to add.'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      itemCount: _products.length,
                      itemBuilder: (context, index) {
                        final shoe = _products[index];
                        return Card(
                          elevation: 2,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              children: [
                                // Thumbnail
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: AppColors.cardBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: shoe.imagePath.isNotEmpty
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(12),
                                          child: Image.network(
                                            _getImageUrl(shoe.imagePath),
                                            fit: BoxFit.contain,
                                            errorBuilder: (c, e, s) => const Icon(Icons.sports_basketball,
                                                color: AppColors.primary, size: 36),
                                          ),
                                        )
                                      : const Icon(Icons.sports_basketball,
                                          color: AppColors.primary, size: 36),
                                ),
                                const SizedBox(width: 12),
                                // Info
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        shoe.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            color: AppColors.secondary),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Brand: ${shoe.brand}',
                                        style: const TextStyle(color: AppColors.grey, fontSize: 12),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary.withOpacity(0.1),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              shoe.category,
                                              style: const TextStyle(
                                                  color: AppColors.primary,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                          const Spacer(),
                                          Text(
                                            '\$${shoe.price.toStringAsFixed(2)}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.primary,
                                                fontSize: 14),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                // Actions: Edit + Delete
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: AppColors.primary, size: 20),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      tooltip: 'Edit Product',
                                      onPressed: () async {
                                        final success = await Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => AddProductScreen(
                                              categories: _categories,
                                              productToEdit: shoe,
                                            ),
                                          ),
                                        );
                                        if (success == true) _fetchProducts(page: _currentPage);
                                      },
                                    ),
                                    const SizedBox(height: 4),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.red, size: 20),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      tooltip: 'Delete Product',
                                      onPressed: () => _deleteProductDialog(shoe),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Pagination controls
            if (_totalPages > 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    // Prev
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _currentPage > 1
                            ? () => _fetchProducts(page: _currentPage - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                        label: const Text('Prev'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: _currentPage > 1 ? AppColors.primary : AppColors.grey.withOpacity(0.4)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Page chips
                    Text(
                      '$_currentPage / $_totalPages',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.secondary),
                    ),
                    const SizedBox(width: 12),
                    // Next
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _currentPage < _totalPages
                            ? () => _fetchProducts(page: _currentPage + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        label: const Text('Next'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: _currentPage < _totalPages ? AppColors.primary : AppColors.grey.withOpacity(0.4)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final success = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddProductScreen(categories: _categories),
            ),
          );
          if (success == true) {
            _fetchProducts(page: _currentPage);
          }
        },
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

// ── ADD PRODUCT SCREEN ───────────────────────────────────────────────────────

class AddProductScreen extends StatefulWidget {
  final List<dynamic> categories;
  final ShoeModel? productToEdit;
  const AddProductScreen({Key? key, required this.categories, this.productToEdit}) : super(key: key);

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();

  final _nameController = TextEditingController();
  final _brandController = TextEditingController(text: 'Nike');
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();

  int? _selectedCategoryId;
  final List<XFile> _selectedImages = [];
  bool _isSubmitting = false;

  // Sizes setup
  final List<String> _availableSizes = ['US 6', 'US 7', 'US 8', 'US 9', 'US 10', 'US 11', 'US 12'];
  final List<String> _selectedSizes = [];

  // Colors setup
  final Map<String, String> _availableColors = {
    'Black': '#000000',
    'White': '#FFFFFF',
    'Red': '#E53935',
    'Blue': '#1E88E5',
    'Green': '#4CAF50',
    'Grey': '#757575',
    'Orange': '#FF9800',
  };
  final List<String> _selectedColors = [];

  @override
  void initState() {
    super.initState();
    if (widget.productToEdit != null) {
      final p = widget.productToEdit!;
      _nameController.text = p.name;
      _brandController.text = p.brand;
      _priceController.text = p.price.toStringAsFixed(2);
      _descriptionController.text = p.description;
      _selectedSizes.addAll(p.sizes);
      _selectedColors.addAll(p.colors);
      // Find the category id matching the category name
      final matchedCat = widget.categories.firstWhere(
        (c) => c['name'] == p.category,
        orElse: () => widget.categories.isNotEmpty ? widget.categories.first : null,
      );
      _selectedCategoryId = matchedCat?['id'];
    } else if (widget.categories.isNotEmpty) {
      _selectedCategoryId = widget.categories.first['id'];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Select Product Image(s)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.secondary),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_rounded, color: AppColors.primary, size: 28),
                      ),
                      const SizedBox(height: 8),
                      const Text('Camera', style: TextStyle(fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.photo_library_rounded, color: AppColors.primary, size: 28),
                      ),
                      const SizedBox(height: 8),
                      const Text('Gallery', style: TextStyle(fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );

    if (source == null) return;

    if (source == ImageSource.gallery) {
      final List<XFile> images = await picker.pickMultiImage(
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (images.isNotEmpty) {
        setState(() {
          _selectedImages.addAll(images);
        });
      }
    } else {
      final XFile? image = await picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );
      if (image != null) {
        setState(() {
          _selectedImages.add(image);
        });
      }
    }
  }

  Future<void> _submitProduct() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedImages.isEmpty && widget.productToEdit == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one image for the product.'),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }
    if (_selectedSizes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one shoe size.'),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }
    if (_selectedColors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one color.'),
          backgroundColor: AppColors.red,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final isEditing = widget.productToEdit != null;

    try {
      String? imageUrl;
      String? imagePublicId;

      if (_selectedImages.isNotEmpty) {
        // Upload new primary image
        final uploadRes = await _apiService.uploadMultipart(
          '/api/upload/product',
          _selectedImages.first.path,
        );
        if (uploadRes.statusCode != 200) {
          final body = jsonDecode(uploadRes.body);
          throw Exception(body['message'] ?? 'Failed to upload product image');
        }
        final uploadData = jsonDecode(uploadRes.body)['data'];
        imageUrl = uploadData['url'];
        imagePublicId = uploadData['filename'];
      } else if (!isEditing) {
        // Creating: image required
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select at least one image.'), backgroundColor: AppColors.red),
        );
        setState(() => _isSubmitting = false);
        return;
      }

      final payload = {
        'name': _nameController.text.trim(),
        'brand': _brandController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'categoryId': _selectedCategoryId,
        'description': _descriptionController.text.trim(),
        'colors': _selectedColors.join(','),
        'sizes': _selectedSizes.join(','),
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (imagePublicId != null) 'imagePublicId': imagePublicId,
      };

      final response = isEditing
          ? await _apiService.put('/api/products/${widget.productToEdit!.id}', payload)
          : await _apiService.post('/api/products', payload);

      if (!isEditing && response.statusCode == 201) {
        // Upload additional gallery images for new product
        final createdProduct = jsonDecode(response.body)['data'];
        final productId = createdProduct['id'];
        for (int i = 1; i < _selectedImages.length; i++) {
          final extraUploadRes = await _apiService.uploadMultipart(
            '/api/upload/product',
            _selectedImages[i].path,
          );
          if (extraUploadRes.statusCode == 200) {
            final extraData = jsonDecode(extraUploadRes.body)['data'];
            await _apiService.post('/api/products/$productId/gallery', {
              'imageUrl': extraData['url'],
              'imagePublicId': extraData['filename'],
            });
          }
        }
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product created successfully!'), backgroundColor: AppColors.green),
          );
        }
      } else if (isEditing && response.statusCode == 200) {
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product updated successfully!'), backgroundColor: AppColors.green),
          );
        }
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['message'] ?? (isEditing ? 'Failed to update product' : 'Failed to create product'));
      }


    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: AppColors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  InputDecoration _getInputDecoration({required String labelText, String? prefixText}) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(
        color: AppColors.grey,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      prefixText: prefixText,
      prefixStyle: const TextStyle(
        color: AppColors.secondary,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      filled: true,
      fillColor: AppColors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.grey.withOpacity(0.3), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF2962FF), width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.red, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.red, width: 1.8),
      ),
    );
  }

  Widget _buildGallerySection() {
    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: _selectedImages.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F5FA),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue.shade100, width: 1),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add_a_photo_outlined, color: Colors.blue.shade700, size: 28),
                    const SizedBox(height: 8),
                    const Text(
                      'Choose Photo',
                      style: TextStyle(
                        color: Color(0xFF8D9099),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final imageIndex = index - 1;
          final file = _selectedImages[imageIndex];

          return Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200, width: 1.5),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: kIsWeb
                        ? Image.network(
                            file.path,
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                          )
                        : Image.file(
                            File(file.path),
                            width: 120,
                            height: 120,
                            fit: BoxFit.cover,
                          ),
                  ),
                ),
                Positioned(
                  right: -6,
                  top: -6,
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedImages.removeAt(imageIndex)),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.close, color: Colors.white, size: 14),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSizeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Sizes',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.secondary,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _availableSizes.map((size) {
            final isSelected = _selectedSizes.contains(size);
            return GestureDetector(
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedSizes.remove(size);
                  } else {
                    _selectedSizes.add(size);
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFF2962FF) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF2962FF) : const Color(0xFFE2E8F0),
                    width: 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFF2962FF).withOpacity(0.25),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : null,
                ),
                child: Text(
                  size,
                  style: TextStyle(
                    color: isSelected ? Colors.white : const Color(0xFF475569),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildColorSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Colors',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.secondary,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _availableColors.entries.map((entry) {
            final name = entry.key;
            final hex = entry.value;
            final color = Color(int.parse(hex.replaceAll('#', '0xFF')));
            final isSelected = _selectedColors.contains(hex);
            return FilterChip(
              showCheckmark: true,
              avatar: CircleAvatar(
                backgroundColor: color,
                radius: 9,
                child: hex == '#FFFFFF'
                    ? Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.grey.shade300, width: 0.5),
                        ),
                      )
                    : null,
              ),
              label: Text(
                name,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF2962FF) : const Color(0xFF475569),
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              selected: isSelected,
              selectedColor: const Color(0xFFE8EFFF),
              backgroundColor: Colors.white,
              checkmarkColor: const Color(0xFF2962FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isSelected ? const Color(0xFF2962FF) : const Color(0xFFE2E8F0),
                  width: 1.5,
                ),
              ),
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedColors.add(hex);
                  } else {
                    _selectedColors.remove(hex);
                  }
                });
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.secondary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.productToEdit != null ? 'Edit Product' : 'Add Product',
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 24,
                  bottom: 110,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGallerySection(),
                      const SizedBox(height: 28),
                      TextFormField(
                        controller: _nameController,
                        decoration: _getInputDecoration(labelText: 'Product Name'),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Product name is required' : null,
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _brandController,
                        decoration: _getInputDecoration(labelText: 'Brand'),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Brand name is required' : null,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 4,
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              decoration: _getInputDecoration(
                                labelText: 'Price (\$)',
                                prefixText: '\$ ',
                              ),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) return 'Required';
                                final parsed = double.tryParse(v);
                                if (parsed == null || parsed <= 0) return 'Invalid';
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 6,
                            child: DropdownButtonFormField<int>(
                              value: _selectedCategoryId,
                              style: const TextStyle(
                                color: AppColors.secondary,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                              icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.grey, size: 28),
                              decoration: _getInputDecoration(labelText: 'Category'),
                              items: widget.categories.map<DropdownMenuItem<int>>((cat) {
                                return DropdownMenuItem<int>(
                                  value: cat['id'],
                                  child: Text(cat['name'] ?? ''),
                                );
                              }).toList(),
                              onChanged: (id) => setState(() => _selectedCategoryId = id),
                              validator: (v) => v == null ? 'Required' : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _descriptionController,
                        minLines: 3,
                        maxLines: 6,
                        decoration: _getInputDecoration(labelText: 'Description'),
                        style: const TextStyle(fontWeight: FontWeight.w400, height: 1.4),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Description is required' : null,
                      ),
                      const SizedBox(height: 28),
                      _buildSizeSection(),
                      const SizedBox(height: 28),
                      _buildColorSection(),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.only(
                  left: 24,
                  right: 24,
                  bottom: 24,
                  top: 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFF8F9FA).withOpacity(0.0),
                      const Color(0xFFF8F9FA).withOpacity(0.85),
                      const Color(0xFFF8F9FA),
                    ],
                    stops: const [0.0, 0.3, 1.0],
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitProduct,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2962FF),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF2962FF).withOpacity(0.6),
                      elevation: 4,
                      shadowColor: const Color(0xFF2962FF).withOpacity(0.4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            widget.productToEdit != null ? 'Update Product' : 'Save Product',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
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

class AddCategoryScreen extends StatefulWidget {
  final Map<String, dynamic>? categoryToEdit;
  const AddCategoryScreen({Key? key, this.categoryToEdit}) : super(key: key);

  @override
  State<AddCategoryScreen> createState() => _AddCategoryScreenState();
}

class _AddCategoryScreenState extends State<AddCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  final _nameController = TextEditingController();
  String? _selectedIconPath;
  String? _existingIconUrl;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.categoryToEdit != null) {
      _nameController.text = widget.categoryToEdit!['name'] ?? '';
      _existingIconUrl = widget.categoryToEdit!['iconUrl'];
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickIconAsset() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 70,
    );
    if (image != null) {
      setState(() {
        _selectedIconPath = image.path;
      });
    }
  }

  String _getImageUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${_apiService.baseUrl}$path';
  }

  Future<void> _submitCategory() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final isEditing = widget.categoryToEdit != null;
      String? iconUrl = isEditing ? _existingIconUrl : null;

      if (_selectedIconPath != null) {
        final uploadRes = await _apiService.uploadMultipart(
          '/api/upload/category',
          _selectedIconPath!,
        );
        if (uploadRes.statusCode == 200) {
          iconUrl = jsonDecode(uploadRes.body)['data']['url'];
        }
      }

      final response = isEditing
          ? await _apiService.put('/api/categories/${widget.categoryToEdit!['id']}', {
              'name': _nameController.text.trim(),
              'iconUrl': iconUrl ?? '',
            })
          : await _apiService.post('/api/categories', {
              'name': _nameController.text.trim(),
              'iconUrl': iconUrl ?? '',
            });

      if (response.statusCode == (isEditing ? 200 : 201)) {
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(isEditing ? 'Category updated successfully!' : 'Category created successfully!'),
              backgroundColor: AppColors.green,
            ),
          );
        }
      } else {
        final body = jsonDecode(response.body);
        throw Exception(body['message'] ?? (isEditing ? 'Failed to update category' : 'Failed to create category'));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString().replaceAll('Exception: ', '')}'),
            backgroundColor: AppColors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  InputDecoration _getInputDecoration({required String labelText, required IconData prefixIcon}) {
    return InputDecoration(
      labelText: labelText,
      labelStyle: const TextStyle(
        color: AppColors.grey,
        fontSize: 14,
        fontWeight: FontWeight.w500,
      ),
      prefixIcon: Icon(prefixIcon, color: const Color(0xFF0052FF), size: 24),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      filled: true,
      fillColor: Colors.white,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: AppColors.grey.withOpacity(0.3), width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF0052FF), width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.red, width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.red, width: 1.8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.secondary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.categoryToEdit != null ? 'Edit Category' : 'Add Category',
          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 24,
                  bottom: 110,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _nameController,
                        decoration: _getInputDecoration(
                          labelText: 'Category Name',
                          prefixIcon: Icons.category_rounded,
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Category name is required' : null,
                      ),
                      const SizedBox(height: 20),
                      GestureDetector(
                        onTap: _pickIconAsset,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.grey.withOpacity(0.3), width: 1.5),
                          ),
                          child: Row(
                            children: [
                              if (_selectedIconPath != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: kIsWeb
                                      ? Image.network(_selectedIconPath!, width: 24, height: 24, fit: BoxFit.cover)
                                      : Image.file(File(_selectedIconPath!), width: 24, height: 24, fit: BoxFit.cover),
                                )
                              else if (_existingIconUrl != null && _existingIconUrl!.isNotEmpty)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.network(_getImageUrl(_existingIconUrl!), width: 24, height: 24, fit: BoxFit.cover),
                                )
                              else
                                const Icon(Icons.image_outlined, color: Color(0xFF0052FF), size: 24),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _selectedIconPath != null
                                      ? _selectedIconPath!.split('/').last
                                      : (_existingIconUrl != null && _existingIconUrl!.isNotEmpty)
                                          ? _existingIconUrl!.split('/').last
                                          : 'Choose Icon/Image (Optional)',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: (_selectedIconPath != null || (_existingIconUrl != null && _existingIconUrl!.isNotEmpty))
                                        ? AppColors.secondary
                                        : const Color(0xFF7E8494),
                                    fontSize: 15,
                                    fontWeight: FontWeight.w400,
                                  ),
                                ),
                              ),
                              if (_selectedIconPath != null || (_existingIconUrl != null && _existingIconUrl!.isNotEmpty))
                                const Icon(Icons.check_circle, color: AppColors.green, size: 20),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.only(
                  left: 24,
                  right: 24,
                  bottom: 24,
                  top: 16,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      const Color(0xFFF8F9FA).withOpacity(0.0),
                      const Color(0xFFF8F9FA).withOpacity(0.85),
                      const Color(0xFFF8F9FA),
                    ],
                    stops: const [0.0, 0.3, 1.0],
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _submitCategory,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0052FF),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFF0052FF).withOpacity(0.6),
                      elevation: 4,
                      shadowColor: const Color(0xFF0052FF).withOpacity(0.3),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Text(
                            widget.categoryToEdit != null ? 'Save Category' : 'Add Category',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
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
