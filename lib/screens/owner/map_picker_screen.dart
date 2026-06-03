import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class MapPickerScreen extends StatefulWidget {
  final LatLng initialCenter;

  const MapPickerScreen({super.key, required this.initialCenter});

  @override
  _MapPickerScreenState createState() => _MapPickerScreenState();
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
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("RADAR INTERFERENCE. TRY AGAIN."),
            backgroundColor: Colors.redAccent));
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
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("DROP ARENA PIN",
            style: TextStyle(
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: -1)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Stack(
        children: [
          // 1. THE MAP — now using Google Maps tiles ✅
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
                // ✅ Google Maps tiles — full detail, no API key needed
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
              child: Icon(Icons.location_on, size: 50, color: Colors.redAccent),
            ),
          ),

          // 3. SEARCH BAR
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Column(
              children: [
                Container(
                  decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(color: Colors.black, width: 3),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(color: Colors.black, offset: Offset(4, 4))
                      ]),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 14),
                    textInputAction: TextInputAction.search,
                    onSubmitted: _searchLocation,
                    decoration: InputDecoration(
                      hintText: "Search city, arena, or street...",
                      hintStyle: const TextStyle(color: Colors.black38),
                      prefixIcon:
                          const Icon(Icons.search, color: Colors.black),
                      suffixIcon: _isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12.0),
                              child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      color: Colors.black, strokeWidth: 2)))
                          : IconButton(
                              icon: const Icon(Icons.close, color: Colors.black),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchResults.clear());
                              }),
                      border: InputBorder.none,
                      contentPadding:
                          const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),

                // SEARCH RESULTS DROPDOWN
                if (_searchResults.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 8.0),
                    constraints: const BoxConstraints(maxHeight: 250),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.black, width: 3),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(color: Colors.black, offset: Offset(4, 4))
                        ]),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _searchResults.length,
                      separatorBuilder: (context, index) => const Divider(
                          color: Colors.black, height: 0, thickness: 2),
                      itemBuilder: (context, index) {
                        var result = _searchResults[index];
                        return ListTile(
                          title: Text(
                              result['display_name'] ?? 'Unknown Location',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w900, fontSize: 12),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis),
                          leading: const Icon(Icons.location_city,
                              color: Colors.black),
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
                  )
              ],
            ),
          ),

          // 4. CONFIRM BUTTON
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: GestureDetector(
              onTap: () => Navigator.pop(context, _currentCenter),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                    color: const Color(0xFF39B54A),
                    border: Border.all(color: Colors.black, width: 4),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: const [
                      BoxShadow(color: Colors.black, offset: Offset(6, 6))
                    ]),
                alignment: Alignment.center,
                child: const Text("CONFIRM FIELD LOCATION",
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: Colors.black,
                        letterSpacing: 1)),
              ),
            ),
          )
        ],
      ),
    );
  }
}