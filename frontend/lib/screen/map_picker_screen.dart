import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import '../utils/app_colors.dart';

class MapPickerScreen extends StatefulWidget {
  const MapPickerScreen({Key? key}) : super(key: key);

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _ProfileScreenState {} // dummy to avoid compiler warning in some linters

class _MapPickerScreenState extends State<MapPickerScreen> {
  final MapController _mapController = MapController();
  LatLng _currentCenter = const LatLng(11.5564, 104.9282); // Phnom Penh coordinates
  String _addressText = 'Resolving address...';
  bool _isResolving = false;

  // Search controls and results state
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _reverseGeocode(_currentCenter);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchAddress(String query) async {
    if (query.trim().isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchResults = [];
    });

    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=json&q=${Uri.encodeComponent(query)}&limit=5',
      );
      final response = await http.get(url, headers: {
        'User-Agent': 'nike_app_assignment',
      });

      if (response.statusCode == 200) {
        final List<dynamic> results = jsonDecode(response.body);
        setState(() {
          _searchResults = results;
        });
      } else {
        debugPrint('[MapPickerScreen] Search failed with status: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('[MapPickerScreen] Search failed: $e');
    } finally {
      setState(() {
        _isSearching = false;
      });
    }
  }

  Future<void> _reverseGeocode(LatLng coordinates) async {
    setState(() {
      _isResolving = true;
      _addressText = 'Resolving address...';
    });

    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=${coordinates.latitude}&lon=${coordinates.longitude}',
      );
      final response = await http.get(url, headers: {
        'User-Agent': 'nike_app_assignment',
      });

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final displayName = body['display_name'];
        if (displayName != null) {
          setState(() {
            _addressText = displayName;
            _isResolving = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint('[MapPickerScreen] Reverse geocoding failed: $e');
    }

    setState(() {
      _addressText = 'Latitude: ${coordinates.latitude.toStringAsFixed(5)}, Longitude: ${coordinates.longitude.toStringAsFixed(5)}';
      _isResolving = false;
    });
    setState(() {
      _isResolving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Select Location',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.secondary),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.secondary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // 1. The Interactive Map
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentCenter,
              initialZoom: 16.0,
              maxZoom: 18.0,
              minZoom: 10.0,
              onPositionChanged: (position, hasGesture) {
                if (hasGesture && position.center != null) {
                  _currentCenter = position.center!;
                }
              },
              onMapEvent: (event) {
                // When the user stops dragging or zooming, trigger reverse geocoding
                if (event is MapEventMoveEnd) {
                  _reverseGeocode(_currentCenter);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.nike_app',
              ),
            ],
          ),

          // 2. Fixed Center Pin Overlay
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 35), // Shifting to sit perfectly at coordinates
              child: Icon(
                Icons.location_on_rounded,
                size: 44,
                color: AppColors.primary,
                shadows: [
                  Shadow(
                    blurRadius: 4.0,
                    color: Colors.black.withOpacity(0.3),
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),

          // 3. Address display and confirm button card
          Positioned(
            bottom: 24,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.15),
                    blurRadius: 20,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Selected Address',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.grey,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.place_rounded,
                          color: AppColors.primary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _isResolving
                            ? const Align(
                                alignment: Alignment.centerLeft,
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                                  ),
                                ),
                              )
                            : Text(
                                _addressText,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.secondary,
                                  height: 1.4,
                                ),
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isResolving
                          ? null
                          : () {
                              Navigator.pop(context, {
                                'addressLine': _addressText,
                                'latitude': _currentCenter.latitude,
                                'longitude': _currentCenter.longitude,
                              });
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Confirm Location',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. Floating Search Bar and Results Dropdown
          Positioned(
            top: MediaQuery.of(context).padding.top + kToolbarHeight + 10,
            left: 20,
            right: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Search Input Card
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 14),
                        child: Icon(Icons.search_rounded, color: AppColors.grey),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (val) => _searchAddress(val),
                          decoration: InputDecoration(
                            hintText: 'Search place or address...',
                            hintStyle: const TextStyle(color: AppColors.grey, fontSize: 14),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                            suffixIcon: _searchController.text.isNotEmpty || _isSearching
                                ? _isSearching
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: Padding(
                                          padding: EdgeInsets.all(12),
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                                          ),
                                        ),
                                      )
                                    : IconButton(
                                        icon: const Icon(Icons.clear_rounded, color: AppColors.grey, size: 20),
                                        onPressed: () {
                                          _searchController.clear();
                                          setState(() {
                                            _searchResults = [];
                                          });
                                        },
                                      )
                                : null,
                          ),
                          onChanged: (val) {
                            setState(() {});
                          },
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.arrow_forward_rounded, color: AppColors.primary),
                        onPressed: () => _searchAddress(_searchController.text),
                      ),
                    ],
                  ),
                ),
                
                // Search results dropdown overlay
                if (_searchResults.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Container(
                    constraints: const BoxConstraints(maxHeight: 250),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: _searchResults.length,
                        separatorBuilder: (context, index) => const Divider(height: 1, color: AppColors.lightGrey),
                        itemBuilder: (context, index) {
                          final result = _searchResults[index];
                          final displayName = result['display_name'] ?? '';
                          return ListTile(
                            leading: const Icon(Icons.location_on_outlined, color: AppColors.primary, size: 20),
                            title: Text(
                              displayName,
                              style: const TextStyle(fontSize: 13, color: AppColors.secondary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            dense: true,
                            onTap: () {
                              final latStr = result['lat'];
                              final lonStr = result['lon'];
                              if (latStr != null && lonStr != null) {
                                final lat = double.tryParse(latStr) ?? 0.0;
                                final lon = double.tryParse(lonStr) ?? 0.0;
                                final targetLatLng = LatLng(lat, lon);
                                
                                setState(() {
                                  _currentCenter = targetLatLng;
                                  _addressText = displayName;
                                  _searchResults = [];
                                  _searchController.text = displayName;
                                });
                                
                                _mapController.move(targetLatLng, 16.0);
                              }
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
