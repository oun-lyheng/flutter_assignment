import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../utils/app_colors.dart';
import '../models/shoe_model.dart';
import '../providers/product_provider.dart';
import '../services/api_service.dart';
import 'detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final bool showNavBar;
  const SearchScreen({Key? key, this.showNavBar = true}) : super(key: key);

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final List<String> _recentSearches = [];
  Timer? _debounce;

  static const int _maxRecent = 6;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ProductProvider>(context, listen: false)
          .setSearchQuery('', fetch: false);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String _getImageUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '${ApiService().baseUrl}$path';
  }

  void _onSearchChanged(String value, ProductProvider provider) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      provider.setSearchQuery(value);
    });
  }

  void _submitSearch(String value, ProductProvider provider) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    provider.setSearchQuery(trimmed);
    _saveToRecent(trimmed);
  }

  void _saveToRecent(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _recentSearches.remove(trimmed);
      _recentSearches.insert(0, trimmed);
      if (_recentSearches.length > _maxRecent) {
        _recentSearches.removeLast();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = Provider.of<ProductProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        title: const Text(
          'Search',
          style: TextStyle(
            color: AppColors.secondary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
        automaticallyImplyLeading: widget.showNavBar,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => _onSearchChanged(v, productProvider),
                onSubmitted: (v) => _submitSearch(v, productProvider),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search shoes...',
                  hintStyle: TextStyle(color: AppColors.grey, fontSize: 14),
                  prefixIcon:
                      const Icon(Icons.search_rounded, color: AppColors.grey),
                  suffixIcon: productProvider.searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, color: AppColors.grey),
                          onPressed: () {
                            _searchController.clear();
                            productProvider.setSearchQuery('');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 16),
                ),
              ),
            ),
          ),
          Expanded(
            child: productProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : productProvider.searchQuery.isEmpty
                    ? _buildDefault(productProvider)
                    : _buildResults(productProvider),
          ),
        ],
      ),
    );
  }

  Widget _buildDefault(ProductProvider productProvider) {
    final popularProducts = productProvider.products.take(3).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Recent Searches',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      color: AppColors.secondary)),
              if (_recentSearches.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _recentSearches.clear()),
                  child: const Text('Clear',
                      style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_recentSearches.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _recentSearches
                  .map((s) => GestureDetector(
                        onTap: () {
                          _searchController.text = s;
                          _searchController.selection =
                              TextSelection.fromPosition(
                            TextPosition(offset: s.length),
                          );
                          productProvider.setSearchQuery(s);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.lightGrey),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.history,
                                  size: 14, color: AppColors.grey),
                              const SizedBox(width: 6),
                              Text(s,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.darkGrey)),
                            ],
                          ),
                        ),
                      ))
                  .toList(),
            )
          else
            Text('No recent searches',
                style: TextStyle(color: AppColors.grey, fontSize: 13)),
          const SizedBox(height: 24),
          const Text('Popular Now',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: AppColors.secondary)),
          const SizedBox(height: 12),
          if (popularProducts.isNotEmpty)
            ...popularProducts
                .map((shoe) => GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => DetailScreen(shoe: shoe)),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: AppColors.cardBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: shoe.imagePath.isNotEmpty
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        _getImageUrl(shoe.imagePath),
                                        width: 60,
                                        height: 60,
                                        fit: BoxFit.cover,
                                        errorBuilder: (c, e, s) => Icon(
                                          Icons.sports_basketball,
                                          size: 30,
                                          color: AppColors.primary
                                              .withOpacity(0.3),
                                        ),
                                      ),
                                    )
                                  : Icon(Icons.sports_basketball,
                                      size: 30,
                                      color:
                                          AppColors.primary.withOpacity(0.3)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(shoe.name,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14)),
                                  Text(shoe.category,
                                      style: TextStyle(
                                          color: AppColors.grey,
                                          fontSize: 12)),
                                ],
                              ),
                            ),
                            Text('\$${shoe.price.toStringAsFixed(0)}',
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ))
                .toList()
          else
            Text('No popular products yet',
                style: TextStyle(color: AppColors.grey, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildResults(ProductProvider productProvider) {
    final results = productProvider.products;

    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded,
                size: 60, color: AppColors.grey.withOpacity(0.5)),
            const SizedBox(height: 16),
            const Text('No results found',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.secondary)),
            const SizedBox(height: 8),
            Text('Try a different search term',
                style: TextStyle(color: AppColors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: results.length,
      itemBuilder: (context, index) {
        final shoe = results[index];
        return GestureDetector(
          onTap: () {
            _saveToRecent(productProvider.searchQuery);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DetailScreen(shoe: shoe)),
            );
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: shoe.imagePath.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            _getImageUrl(shoe.imagePath),
                            width: 70,
                            height: 70,
                            fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => Icon(
                              Icons.sports_basketball,
                              size: 30,
                              color: AppColors.primary.withOpacity(0.3),
                            ),
                          ),
                        )
                      : Icon(Icons.sports_basketball,
                          size: 35,
                          color: AppColors.primary.withOpacity(0.3)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(shoe.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.secondary)),
                      const SizedBox(height: 2),
                      Text(shoe.category,
                          style:
                              TextStyle(color: AppColors.grey, fontSize: 12)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 13, color: Colors.amber),
                          const SizedBox(width: 2),
                          Text(shoe.rating.toString(),
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.grey)),
                        ],
                      ),
                    ],
                  ),
                ),
                Text('\$${shoe.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 15)),
              ],
            ),
          ),
        );
      },
    );
  }
}