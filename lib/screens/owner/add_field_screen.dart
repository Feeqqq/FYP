import 'package:flutter/material.dart';
import '../../data/field_repository.dart';
import '../../data/supabase_client.dart';
import '../../models/user_model.dart';

import 'package:latlong2/latlong.dart';
import 'map_picker_screen.dart';

class AddFieldScreen extends StatefulWidget {
  final JomBolaUser user;

  const AddFieldScreen({super.key, required this.user});

  @override
  _AddFieldScreenState createState() => _AddFieldScreenState();
}

class _AddFieldScreenState extends State<AddFieldScreen> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();

  bool _isLoading = false;

  double? _latitude;
  double? _longitude;

  final List<String> _availableFacilities = [
    "⚽ TURF",
    "🚗 PARKING",
    "🚿 SHOWERS",
    "☕ CAFE",
    "🎽 BIBS",
    "🌙 FLOODLIGHTS"
  ];
  final List<String> _selectedFacilities = ["⚽ TURF"];

  void _toggleFacility(String facility) {
    setState(() {
      _selectedFacilities.contains(facility)
          ? _selectedFacilities.remove(facility)
          : _selectedFacilities.add(facility);
    });
  }

  Future<void> _openMapPicker() async {
    LatLng startingPoint = _latitude != null && _longitude != null
        ? LatLng(_latitude!, _longitude!)
        : const LatLng(3.1390, 101.6869);

    final LatLng? selectedLocation = await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => MapPickerScreen(initialCenter: startingPoint)),
    );

    if (selectedLocation != null) {
      setState(() {
        _latitude = selectedLocation.latitude;
        _longitude = selectedLocation.longitude;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("SATELLITE COORDINATES LOCKED.",
                style: TextStyle(
                    fontWeight: FontWeight.w900, color: Colors.black)),
            backgroundColor: Color(0xFF39B54A),
          ),
        );
      }
    }
  }

  Future<void> _submitArena() async {
    if (_nameController.text.isEmpty || _locationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("FILL ALL INFORMATION.",
                style: TextStyle(fontWeight: FontWeight.w900))),
      );
      return;
    }

    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("YOU MUST DROP A PIN ON THE MAP.",
              style: TextStyle(
                  fontWeight: FontWeight.w900, color: Colors.white)),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    // ✅ Auto-generate Google Maps link from pin coordinates
    final String autoMapLink =
        'https://www.google.com/maps?q=$_latitude,$_longitude';

    try {
      await FieldRepository.addField({
        'ownerId': widget.user.uid,
        'ownerEmail': widget.user.email,
        'fieldName': _nameController.text.trim(),
        'location': _locationController.text.trim(),
        'mapLink': autoMapLink,
        'latitude': _latitude,
        'longitude': _longitude,
        'facilities': _selectedFacilities,
        'isApproved': false,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("SENT TO HQ FOR APPROVAL.",
                style: TextStyle(fontWeight: FontWeight.w900)),
            backgroundColor: Color(0xFF39B54A),
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Error: ${errorMessage(e)}")));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFF6B00),
        title: const Text("NEW ARENA",
            style:
                TextStyle(fontWeight: FontWeight.w900, color: Colors.black)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4.0),
            child: Container(color: Colors.black, height: 4.0)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("BUILD YOUR\nEMPIRE.",
                style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -2,
                    height: 1.0)),
            const SizedBox(height: 32),

            _buildNeoInput(
                controller: _nameController,
                hint: "Arena Name (e.g. KV Rhino)",
                icon: Icons.sports_soccer),
            const SizedBox(height: 16),

            _buildNeoInput(
                controller: _locationController,
                hint: "City / Area (e.g. Petaling Jaya)",
                icon: Icons.location_city),
            const SizedBox(height: 24),

            // 🔥 RADAR PIN DROP — now the single source of truth
            const Text("RADAR PIN DROP",
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: -1)),
            const SizedBox(height: 4),
            const Text(
              "Drop a pin to set your arena's location.\nThis is used for player radar AND auto-generates your Google Maps link.",
              style: TextStyle(fontSize: 12, color: Colors.black54, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color:
                    _latitude != null ? const Color(0xFF39B54A) : Colors.white,
                border: Border.all(color: Colors.black, width: 3),
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(color: Colors.black, offset: Offset(4, 4))
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    _latitude != null
                        ? Icons.satellite_alt
                        : Icons.map_outlined,
                    size: 40,
                    color:
                        _latitude != null ? Colors.white : Colors.redAccent,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _latitude != null
                        ? "COORDINATES LOCKED"
                        : "GPS NOT SET",
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        color: _latitude != null ? Colors.white : Colors.black),
                  ),
                  if (_latitude != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      "LAT: ${_latitude!.toStringAsFixed(4)} | LNG: ${_longitude!.toStringAsFixed(4)}",
                      style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                          color: Colors.black54),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "📍 maps link auto-generated",
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 10,
                          color: Colors.white.withOpacity(0.8)),
                    ),
                  ],
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: _openMapPicker,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 12, horizontal: 24),
                      decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        _latitude != null
                            ? "ADJUST ON MAP"
                            : "OPEN INTERACTIVE MAP",
                        style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontSize: 12,
                            letterSpacing: 1),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            const Text("FACILITIES",
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    letterSpacing: -1)),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: _availableFacilities
                  .map((f) => _buildTactilePill(f))
                  .toList(),
            ),
            const SizedBox(height: 60),

            _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.black))
                : GestureDetector(
                    onTap: _submitArena,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                                color: Color(0xFFFF6B00),
                                offset: Offset(6, 6))
                          ]),
                      alignment: Alignment.center,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text("SUBMIT TO HQ",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18)),
                        ],
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildNeoInput(
      {required TextEditingController controller,
      required String hint,
      required IconData icon}) {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(color: Colors.black, offset: Offset(4, 4))
          ]),
      child: TextField(
        controller: controller,
        style:
            const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
        decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: Colors.black),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 18)),
      ),
    );
  }

  Widget _buildTactilePill(String facility) {
    bool isSelected = _selectedFacilities.contains(facility);
    return GestureDetector(
      onTap: () => _toggleFacility(facility),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.white,
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(30),
          boxShadow: isSelected
              ? []
              : const [
                  BoxShadow(color: Colors.black, offset: Offset(3, 3))
                ],
        ),
        child: Text(facility,
            style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: isSelected ? Colors.white : Colors.black)),
      ),
    );
  }
}