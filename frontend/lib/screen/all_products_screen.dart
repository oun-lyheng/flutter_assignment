import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/shoe_model.dart';
import '../models/category_model.dart';
import '../services/api_service.dart';
import '../utils/app_colors.dart';
import 'detail_screen.dart';

class AllProductsScreen extends StatefulWidget {
  final String title;
  final String? initialSort; // e.g. 'price_asc', 'rating_desc'
  final int? initialCategoryId;

  const AllProductsScreen({
    Key? key,
    this.title = 'All Products',
    this.initialSort,
    this.initialCategoryId,
  }) : super(key: key);

  @override
  State<AllProductsScreen> createState() => _AllProductsScreenState();
}

class _AllProductsScreenState extends State<AllProductsScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _debounce;

  List<ShoeModel> _products = [];
  List<CategoryModel> _categories = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;

  int _currentPage = 1;
  int _totalPages = 1;
  int _totalItems = 0;
  static const int _pageSize = 12;

  String _searchQuery = '';
  int? _selectedCategoryId;
  String? _selectedSort;

  static const List<Map<String, String>> _sortOptions = [
    {'label': 'Newest', 'value': ''},
    {'label': 'Price ↑', 'value': 'price_asc'},
    {'label': 'Price ↓', 'value': 'price_desc'},
    {'label': 'Top Rated', 'value': 'rating_desc'},
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialCategoryId;
    _selectedSort = widget.initialSort;
    _fetchCategories();
    _fetchProducts(page: 1, reset: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  String _getImageUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${_apiService.baseUrl}$path';
  }

  Future<void> _fetchCategories() async {
    try {
      final response = await _apiService.get('/api/categories', requireAuth: false);
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final List list = body['data'] ?? [];
          if (mounted) {
            setState(() {
              _categories = list.map((e) => CategoryModel.fromJson(e)).toList();
            });
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchProducts({int page = 1, bool reset = false}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _products = [];
      });
    } else {
      setState(() => _isLoadingMore = true);
    }

    try {
      final Map<String, String> params = {
        'page': page.toString(),
        'limit': _pageSize.toString(),
      };
      if (_searchQuery.isNotEmpty) params['search'] = _searchQuery;
      if (_selectedCategoryId != null) params['categoryId'] = _selectedCategoryId.toString();
      if (_selectedSort != null && _selectedSort!.isNotEmpty) params['sort'] = _selectedSort!;

      final query = Uri(queryParameters: params).query;
      final response = await _apiService.get('/api/products?$query', requireAuth: false);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        if (body['status'] == 'success') {
          final data = body['data'];
          final List list = data['products'] ?? [];
          final fetchedProducts = list.map((e) => ShoeModel.fromJson(e)).toList();
          if (mounted) {
            setState(() {
              _currentPage = data['currentPage'] ?? page;
              _totalPages = data['totalPages'] ?? 1;
              _totalItems = data['totalItems'] ?? 0;
              if (reset) {
                _products = fetchedProducts;
              } else {
                _products.addAll(fetchedProducts);
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      setState(() => _searchQuery = value.trim());
      _fetchProducts(page: 1, reset: true);
    });
  }

  void _selectCategory(int? categoryId) {
    setState(() => _selectedCategoryId = categoryId);
    _fetchProducts(page: 1, reset: true);
  }

  void _selectSort(String? sortVal) {
    setState(() => _selectedSort = sortVal);
    _fetchProducts(page: 1, reset: true);
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Search products...',
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
          prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary, size: 22),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, color: AppColors.grey, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    if (_categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length + 1,
        itemBuilder: (context, index) {
          final isAll = index == 0;
          final categoryId = isAll ? null : _categories[index - 1].id;
          final label = isAll ? 'All' : _categories[index - 1].name;
          final isSelected = _selectedCategoryId == (isAll ? null : int.tryParse(categoryId ?? ''));

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => _selectCategory(isAll ? null : int.tryParse(categoryId ?? '')),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isSelected ? AppColors.primary : Colors.grey.withOpacity(0.3),
                  ),
                  boxShadow: isSelected
                      ? [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))]
                      : [],
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: isSelected ? Colors.white : AppColors.grey,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSortRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          Text(
            '$_totalItems product${_totalItems != 1 ? 's' : ''}',
            style: const TextStyle(fontSize: 13, color: AppColors.grey, fontWeight: FontWeight.w500),
          ),
          const Spacer(),
          const Text('Sort: ', style: TextStyle(fontSize: 13, color: AppColors.grey)),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedSort ?? '',
              style: const TextStyle(color: AppColors.secondary, fontWeight: FontWeight.w600, fontSize: 13),
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: AppColors.primary),
              borderRadius: BorderRadius.circular(12),
              items: _sortOptions.map((opt) {
                return DropdownMenuItem<String>(
                  value: opt['value'],
                  child: Text(opt['label']!),
                );
              }).toList(),
              onChanged: (val) => _selectSort(val),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid() {
    if (_isLoading) {
      return const Expanded(
        child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
    }
    if (_products.isEmpty) {
      return Expanded(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off_rounded, size: 64, color: Colors.grey[300]),
              const SizedBox(height: 16),
              Text(
                'No products found',
                style: TextStyle(fontSize: 16, color: Colors.grey[500], fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              Text('Try adjusting your search or filters', style: TextStyle(fontSize: 13, color: Colors.grey[400])),
            ],
          ),
        ),
      );
    }

    return Expanded(
      child: GridView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.72,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: _products.length + (_isLoadingMore ? 2 : 0),
        itemBuilder: (context, index) {
          if (index >= _products.length) {
            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2)),
            );
          }
          final shoe = _products[index];
          return _ProductCard(shoe: shoe, getImageUrl: _getImageUrl);
        },
      ),
    );
  }

  Widget _buildPaginationBar() {
    if (_totalPages <= 1) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.15))),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _currentPage > 1
                  ? () => _fetchProducts(page: _currentPage - 1, reset: true)
                  : null,
              icon: const Icon(Icons.chevron_left_rounded, size: 18),
              label: const Text('Prev'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(
                  color: _currentPage > 1 ? AppColors.primary : Colors.grey.withOpacity(0.3),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '$_currentPage / $_totalPages',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.secondary),
            ),
          ),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _currentPage < _totalPages
                  ? () => _fetchProducts(page: _currentPage + 1, reset: true)
                  : null,
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
              label: const Text('Next'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(
                  color: _currentPage < _totalPages ? AppColors.primary : Colors.grey.withOpacity(0.3),
                ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.secondary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.secondary,
            fontSize: 18,
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSearchBar(),
          const SizedBox(height: 12),
          _buildCategoryChips(),
          _buildSortRow(),
          _buildProductGrid(),
          _buildPaginationBar(),
        ],
      ),
    );
  }
}

// ── Product Card ─────────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  final ShoeModel shoe;
  final String Function(String) getImageUrl;

  const _ProductCard({required this.shoe, required this.getImageUrl});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DetailScreen(shoe: shoe)),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                ),
                child: shoe.imagePath.isNotEmpty
                    ? ClipRRect(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                        child: Image.network(
                          getImageUrl(shoe.imagePath),
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => const Center(
                            child: Icon(Icons.sports_basketball, color: AppColors.primary, size: 40),
                          ),
                        ),
                      )
                    : const Center(
                        child: Icon(Icons.sports_basketball, color: AppColors.primary, size: 40),
                      ),
              ),
            ),
            // Product Info
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shoe.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    shoe.brand,
                    style: const TextStyle(fontSize: 11, color: AppColors.grey),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 14),
                      const SizedBox(width: 2),
                      Text(
                        shoe.rating.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.secondary),
                      ),
                      const Spacer(),
                      Text(
                        '\$${shoe.price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
