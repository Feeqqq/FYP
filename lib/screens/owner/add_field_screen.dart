import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/field_repository.dart';
import '../../data/supabase_client.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
import 'map_picker_screen.dart';

class AddFieldScreen extends StatefulWidget {
  final JomBolaUser user;

  const AddFieldScreen({super.key, required this.user});

  @override
  State<AddFieldScreen> createState() => _AddFieldScreenState();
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
        builder: (_) => MapPickerScreen(initialCenter: startingPoint),
      ),
    );

    if (selectedLocation != null) {
      setState(() {
        _latitude = selectedLocation.latitude;
        _longitude = selectedLocation.longitude;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "SATELLITE COORDINATES LOCKED.",
              style: TextStyle(color: Volt.onVolt),
            ),
            backgroundColor: Volt.volt,
          ),
        );
      }
    }
  }

  Future<void> _submitArena() async {
    if (_nameController.text.isEmpty || _locationController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("FILL ALL INFORMATION."),
          backgroundColor: Volt.red,
        ),
      );
      return;
    }

    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("YOU MUST DROP A PIN ON THE MAP."),
          backgroundColor: Volt.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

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
            content: Text(
              "SENT TO HQ FOR APPROVAL.",
              style: TextStyle(color: Volt.onVolt),
            ),
            backgroundColor: Volt.volt,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: ${errorMessage(e)}"),
            backgroundColor: Volt.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCoords = _latitude != null && _longitude != null;

    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Volt.pagePad,
              vertical: 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    VoltIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const VoltGap(w: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          VoltEyebrow('NEW ARENA'),
                          VoltGap(h: 4),
                          VoltTitle('BUILD YOUR EMPIRE.', size: 27),
                        ],
                      ),
                    ),
                  ],
                ),

                const VoltGap(h: 26),

                VoltField(
                  controller: _nameController,
                  hint: 'Arena Name (e.g. KV Rhino)',
                  icon: Icons.sports_soccer_outlined,
                ),
                const VoltGap(h: 12),
                VoltField(
                  controller: _locationController,
                  hint: 'City / Area (e.g. Petaling Jaya)',
                  icon: Icons.location_city_outlined,
                ),

                const VoltGap(h: 28),

                const VoltSectionHeader('RADAR PIN DROP'),
                const VoltGap(h: 6),
                Text(
                  "Drop a pin to set your arena's location.\nThis is used for player radar AND auto-generates your Google Maps link.",
                  style: Volt.body(size: 12, color: Volt.muted, height: 1.5),
                ),
                const VoltGap(h: 12),

                VoltCard(
                  watermark: hasCoords ? 'GPS' : null,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: hasCoords ? Volt.voltDim : Volt.heatDim,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: hasCoords ? Volt.volt : Volt.heat,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          hasCoords
                              ? Icons.satellite_alt
                              : Icons.map_outlined,
                          size: 26,
                          color: hasCoords ? Volt.volt : Volt.heatTint,
                        ),
                      ),
                      const VoltGap(h: 14),
                      VoltTitle(
                        hasCoords ? 'COORDINATES LOCKED' : 'GPS NOT SET',
                        size: 22,
                        color: hasCoords ? Volt.volt : Volt.ink,
                      ),
                      if (hasCoords) ...[
                        const VoltGap(h: 6),
                        Text(
                          "LAT: ${_latitude!.toStringAsFixed(4)} | LNG: ${_longitude!.toStringAsFixed(4)}",
                          style: Volt.eyebrow(color: Volt.muted),
                        ),
                        const VoltGap(h: 6),
                        VoltTag('MAPS LINK AUTO-GENERATED',
                            tone: VoltTagTone.volt),
                      ],
                      const VoltGap(h: 18),
                      VoltButton(
                        hasCoords ? 'ADJUST ON MAP' : 'OPEN INTERACTIVE MAP',
                        variant: hasCoords
                            ? VoltButtonVariant.dark
                            : VoltButtonVariant.primary,
                        height: 46,
                        arrow: !hasCoords,
                        onTap: _openMapPicker,
                      ),
                    ],
                  ),
                ),

                const VoltGap(h: 28),
                const VoltSectionHeader('FACILITIES'),
                const VoltGap(h: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableFacilities
                      .map(
                        (f) => VoltChip(
                          f,
                          selected: _selectedFacilities.contains(f),
                          onTap: () => _toggleFacility(f),
                        ),
                      )
                      .toList(),
                ),

                const VoltGap(h: 36),

                VoltButton(
                  'SUBMIT TO HQ',
                  arrow: true,
                  height: 58,
                  busy: _isLoading,
                  onTap: _submitArena,
                ),
                const VoltGap(h: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
