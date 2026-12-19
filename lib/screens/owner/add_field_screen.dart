import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../data/field_repository.dart';
import '../../data/supabase_client.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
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
              style: TextStyle(color: Ui.onVolt),
            ),
            backgroundColor: Ui.volt,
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
          backgroundColor: Ui.red,
        ),
      );
      return;
    }

    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("YOU MUST DROP A PIN ON THE MAP."),
          backgroundColor: Ui.red,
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
              style: TextStyle(color: Ui.onVolt),
            ),
            backgroundColor: Ui.volt,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: ${errorMessage(e)}"),
            backgroundColor: Ui.red,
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
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: Ui.pagePad,
              vertical: 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header
                Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiEyebrow('NEW ARENA'),
                          UiGap(h: 4),
                          UiTitle('BUILD YOUR EMPIRE.', size: 27),
                        ],
                      ),
                    ),
                  ],
                ),

                const UiGap(h: 26),

                UiField(
                  controller: _nameController,
                  hint: 'Arena Name (e.g. KV Rhino)',
                  icon: Icons.sports_soccer_outlined,
                ),
                const UiGap(h: 12),
                UiField(
                  controller: _locationController,
                  hint: 'City / Area (e.g. Petaling Jaya)',
                  icon: Icons.location_city_outlined,
                ),

                const UiGap(h: 28),

                const UiSectionHeader('RADAR PIN DROP'),
                const UiGap(h: 6),
                Text(
                  "Drop a pin to set your arena's location.\nThis is used for player radar AND auto-generates your Google Maps link.",
                  style: Ui.body(size: 12, color: Ui.muted, height: 1.5),
                ),
                const UiGap(h: 12),

                UiCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: hasCoords ? Ui.voltDim : Ui.heatDim,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: hasCoords ? Ui.volt : Ui.heat,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          hasCoords
                              ? Icons.satellite_alt
                              : Icons.map_outlined,
                          size: 26,
                          color: hasCoords ? Ui.volt : Ui.heatTint,
                        ),
                      ),
                      const UiGap(h: 14),
                      UiTitle(
                        hasCoords ? 'COORDINATES LOCKED' : 'GPS NOT SET',
                        size: 22,
                        color: hasCoords ? Ui.volt : Ui.ink,
                      ),
                      if (hasCoords) ...[
                        const UiGap(h: 6),
                        Text(
                          "LAT: ${_latitude!.toStringAsFixed(4)} | LNG: ${_longitude!.toStringAsFixed(4)}",
                          style: Ui.eyebrow(color: Ui.muted),
                        ),
                        const UiGap(h: 6),
                        UiTag('MAPS LINK AUTO-GENERATED',
                            tone: UiTagTone.volt),
                      ],
                      const UiGap(h: 18),
                      UiButton(
                        hasCoords ? 'ADJUST ON MAP' : 'OPEN INTERACTIVE MAP',
                        variant: hasCoords
                            ? UiButtonVariant.dark
                            : UiButtonVariant.primary,
                        height: 46,
                        arrow: !hasCoords,
                        onTap: _openMapPicker,
                      ),
                    ],
                  ),
                ),

                const UiGap(h: 28),
                const UiSectionHeader('FACILITIES'),
                const UiGap(h: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availableFacilities
                      .map(
                        (f) => UiChip(
                          f,
                          selected: _selectedFacilities.contains(f),
                          onTap: () => _toggleFacility(f),
                        ),
                      )
                      .toList(),
                ),

                const UiGap(h: 36),

                UiButton(
                  'SUBMIT TO HQ',
                  arrow: true,
                  height: 58,
                  busy: _isLoading,
                  onTap: _submitArena,
                ),
                const UiGap(h: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
