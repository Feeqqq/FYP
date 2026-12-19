import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../theme/volt.dart';
import '../../widgets/volt.dart';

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

  Future<void> _searchLocation(String query) async {
    if (query.isEmpty) return;

    setState(() {
      _isSearching = true;
      _searchResults = [];
    });

    try {
      final response = await http.get(
        Uri.parse(
            'https://nominatim.openstreetmap.org/search?q=$query&format=json&limit=5&countrycodes=my'),
        headers: {'User-Agent': 'JomBolaApp/1.0'},
      );

      if (response.statusCode == 200) {
        setState(() {
          _searchResults = json.decode(response.body);
          _isSearching = false;
        });
      } else {
        throw Exception("Search failed");
      }
    } catch (e) {
      setState(() => _isSearching = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("RADAR INTERFERENCE. TRY AGAIN."),
            backgroundColor: Volt.red,
          ),
        );
      }
    }
  }

  void _flyToLocation(double lat, double lng) {
    LatLng newLocation = LatLng(lat, lng);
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
      backgroundColor: Volt.canvas,
      appBar: AppBar(
        backgroundColor: Volt.canvas,
        elevation: 0,
        foregroundColor: Volt.ink,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: VoltIconButton(
              Icons.arrow_back,
              size: 38,
              onTap: () => Navigator.pop(context),
            ),
          ),
        ),
        title: const VoltTitle('DROP ARENA PIN', size: 22),
      ),
      body: Stack(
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

          // 2. THE TARGETING CROSSHAIR
          const Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: 40.0),
              child: Icon(Icons.location_on, size: 50, color: Volt.heat),
            ),
          ),

          // 3. SEARCH BAR
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                VoltPanel(
                  padding: EdgeInsets.zero,
                  child: TextField(
                    controller: _searchController,
                    cursorColor: Volt.volt,
                    style: Volt.body(
                      size: 13.5,
                      color: Volt.ink,
                      weight: FontWeight.w600,
                    ),
                    textInputAction: TextInputAction.search,
                    onSubmitted: _searchLocation,
                    decoration: InputDecoration(
                      filled: false,
                      hintText: "Search city, arena, or street...",
                      hintStyle: Volt.body(
                        size: 13,
                        color: Volt.muted,
                        weight: FontWeight.w600,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: Volt.muted,
                      ),
                      suffixIcon: _isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(14.0),
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  color: Volt.volt,
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              icon: const Icon(Icons.close, color: Volt.muted),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchResults.clear());
                              },
                            ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),

                // SEARCH RESULTS DROPDOWN
                if (_searchResults.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: VoltPanel(
                      padding: EdgeInsets.zero,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 250),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _searchResults.length,
                          separatorBuilder: (context, index) => const Divider(
                            color: Volt.hairline,
                            height: 1,
                          ),
                          itemBuilder: (context, index) {
                            var result = _searchResults[index];
                            return ListTile(
                              title: Text(
                                result['display_name'] ?? 'Unknown Location',
                                style: Volt.body(
                                  size: 12,
                                  color: Volt.ink,
                                  weight: FontWeight.w600,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              leading: const Icon(
                                Icons.location_city_outlined,
                                color: Volt.volt,
                              ),
                              onTap: () {
                                double lat =
                                    double.parse(result['lat'].toString());
                                double lon =
                                    double.parse(result['lon'].toString());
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

          // 4. CONFIRM BUTTON
          Positioned(
            bottom: 24,
            left: Volt.pagePad,
            right: Volt.pagePad,
            child: VoltButton(
              'CONFIRM FIELD LOCATION',
              arrow: true,
              height: 56,
              onTap: () => Navigator.pop(context, _currentCenter),
            ),
          ),
        ],
      ),
    );
  }
}
