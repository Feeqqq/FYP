import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class MapPickerScreen extends StatefulWidget {
  final LatLng initialCenter;

  const MapPickerScreen({super.key, required this.initialCenter});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late LatLng _currentCenter;
  final MapController _mapController = MapController();

  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _currentCenter = widget.initialCenter;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchResults = [];
    });

    try {
      final response = await http.get(
        Uri.parse(
          'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5&countrycodes=my',
        ),
        headers: {'User-Agent': 'JomBolaApp/1.0'},
      );

      if (response.statusCode == 200) {
        setState(() {
          _searchResults = json.decode(response.body);
          _isSearching = false;
        });
      } else {
        throw Exception('Search failed');
      }
    } catch (e) {
      setState(() => _isSearching = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Couldn't search location. Try again."),
            backgroundColor: Ui.red,
          ),
        );
      }
    }
  }

  void _flyToLocation(double lat, double lng) {
    final LatLng newLocation = LatLng(lat, lng);
    setState(() {
      _currentCenter = newLocation;
      _searchResults = [];
      _searchController.clear();
    });
    _mapController.move(newLocation, 16.0);
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Ui.canvas,
      body: Column(
        children: [
          // Flat header bar
          Container(
            decoration: const BoxDecoration(
              color: Ui.canvas,
              border: Border(bottom: BorderSide(color: Ui.hairline)),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Ui.pagePad,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 12),
                    const Expanded(
                      child: UiTitle('Drop arena pin', size: 15),
                    ),
                    UiButton(
                      'Save',
                      height: 36,
                      expand: false,
                      onTap: () => Navigator.pop(context, _currentCenter),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: Stack(
              children: [
                // 1. THE MAP — kept intact
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentCenter,
                    initialZoom: 15.0,
                    onPositionChanged: (MapCamera camera, bool hasGesture) {
                      if (hasGesture) {
                        setState(() => _currentCenter = camera.center);
                      }
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                      subdomains: const ['0', '1', '2', '3'],
                    ),
                  ],
                ),

                // 2. TARGETING PIN
                const Center(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 40.0),
                    child: Icon(Icons.location_on, size: 44, color: Ui.heat),
                  ),
                ),

                // 3. SEARCH BAR
                Positioned(
                  top: 12,
                  left: Ui.pagePad,
                  right: Ui.pagePad,
                  child: Column(
                    children: [
                      UiPanel(
                        padding: EdgeInsets.zero,
                        child: TextField(
                          controller: _searchController,
                          cursorColor: Ui.volt,
                          style: Ui.body(size: 13, color: Ui.ink),
                          textInputAction: TextInputAction.search,
                          onSubmitted: _searchLocation,
                          decoration: InputDecoration(
                            filled: false,
                            hintText: 'Search city, arena, or street...',
                            hintStyle: Ui.body(size: 13, color: Ui.dim),
                            prefixIcon: const Icon(
                              Icons.search,
                              size: 18,
                              color: Ui.muted,
                            ),
                            suffixIcon: _isSearching
                                ? const Padding(
                                    padding: EdgeInsets.all(14.0),
                                    child: SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        color: Ui.ink,
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  )
                                : IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      size: 18,
                                      color: Ui.muted,
                                    ),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchResults.clear());
                                    },
                                  ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 14),
                          ),
                        ),
                      ),

                      // Search results dropdown
                      if (_searchResults.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: UiPanel(
                            padding: EdgeInsets.zero,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxHeight: 240),
                              child: ListView.separated(
                                shrinkWrap: true,
                                itemCount: _searchResults.length,
                                separatorBuilder: (context, index) =>
                                    const Divider(
                                  color: Ui.hairline,
                                  height: 1,
                                ),
                                itemBuilder: (context, index) {
                                  final result = _searchResults[index];
                                  return ListTile(
                                    title: Text(
                                      result['display_name'] ??
                                          'Unknown location',
                                      style: Ui.body(size: 12, color: Ui.ink),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    leading: const Icon(
                                      Icons.location_city_outlined,
                                      size: 18,
                                      color: Ui.muted,
                                    ),
                                    onTap: () {
                                      final double lat = double.parse(
                                        result['lat'].toString(),
                                      );
                                      final double lon = double.parse(
                                        result['lon'].toString(),
                                      );
                                      _flyToLocation(lat, lon);
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // 4. Coordinates bar
                Positioned(
                  bottom: 16,
                  left: Ui.pagePad,
                  right: Ui.pagePad,
                  child: SafeArea(
                    top: false,
                    child: UiPanel(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.my_location,
                            size: 15,
                            color: Ui.muted,
                          ),
                          const UiGap(w: 8),
                          Expanded(
                            child: Text(
                              '${_currentCenter.latitude.toStringAsFixed(5)}, ${_currentCenter.longitude.toStringAsFixed(5)}',
                              style: Ui.body(size: 12, color: Ui.ink),
                            ),
                          ),
                          Text(
                            'Move map to adjust',
                            style: Ui.body(size: 11, color: Ui.dim),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
