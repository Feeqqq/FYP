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

  // Stored data values kept exact for FieldRepository compatibility.
  final List<String> _availableFacilities = [
    '⚽ TURF',
    '🚗 PARKING',
    '🚿 SHOWERS',
    '☕ CAFE',
    '🎽 BIBS',
    '🌙 FLOODLIGHTS',
  ];
  final List<String> _selectedFacilities = ['⚽ TURF'];

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  String _facilityDisplayLabel(String raw) {
    switch (raw) {
      case '⚽ TURF':
        return 'Turf';
      case '🚗 PARKING':
        return 'Parking';
      case '🚿 SHOWERS':
        return 'Showers';
      case '☕ CAFE':
        return 'Cafe';
      case '🎽 BIBS':
        return 'Bibs';
      case '🌙 FLOODLIGHTS':
        return 'Floodlights';
      default:
        return raw;
    }
  }

  void _toggleFacility(String facility) {
    setState(() {
      _selectedFacilities.contains(facility)
          ? _selectedFacilities.remove(facility)
          : _selectedFacilities.add(facility);
    });
  }

  Future<void> _openMapPicker() async {
    final LatLng startingPoint = _latitude != null && _longitude != null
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
              'Location coordinates locked.',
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
          content: Text('Fill in arena name and location.'),
          backgroundColor: Ui.red,
        ),
      );
      return;
    }

    if (_latitude == null || _longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Drop a pin on the map first.'),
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
              'Sent to HQ for approval.',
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
            content: Text('Error: ${errorMessage(e)}'),
            backgroundColor: Ui.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool hasCoords = _latitude != null && _longitude != null;

    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  12,
                  Ui.pagePad,
                  12,
                ),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiEyebrow('New arena'),
                          UiGap(h: 2),
                          UiTitle('Add arena', size: 24),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad,
                    8,
                    Ui.pagePad,
                    24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Arena name',
                        style: Ui.body(
                          size: 12,
                          color: Ui.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const UiGap(h: 6),
                      UiField(
                        controller: _nameController,
                        hint: 'e.g. KV Rhino',
                      ),

                      const UiGap(h: 14),

                      Text(
                        'City or area',
                        style: Ui.body(
                          size: 12,
                          color: Ui.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const UiGap(h: 6),
                      UiField(
                        controller: _locationController,
                        hint: 'e.g. Petaling Jaya',
                      ),

                      const UiGap(h: 24),

                      const UiSectionHeader('Location pin'),
                      const UiGap(h: 4),
                      Text(
                        'Drop a pin to set distance matching and auto-generate your Google Maps link.',
                        style: Ui.body(size: 12, color: Ui.muted),
                      ),
                      const UiGap(h: 10),

                      UiCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: UiTitle(
                                    hasCoords ? 'Location set' : 'Pin not set',
                                    size: 17,
                                  ),
                                ),
                                UiTag(
                                  hasCoords ? 'Locked' : 'Required',
                                  tone: hasCoords
                                      ? UiTagTone.volt
                                      : UiTagTone.orange,
                                ),
                              ],
                            ),
                            if (hasCoords) ...[
                              const UiGap(h: 6),
                              Text(
                                '${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)} · Maps link ready',
                                style: Ui.body(size: 12, color: Ui.muted),
                              ),
                            ],
                            const UiGap(h: 12),
                            UiButton(
                              hasCoords ? 'Adjust on map' : 'Open map',
                              variant: UiButtonVariant.ghost,
                              height: 40,
                              onTap: _openMapPicker,
                            ),
                          ],
                        ),
                      ),

                      const UiGap(h: 24),
                      const UiSectionHeader('Facilities'),
                      const UiGap(h: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _availableFacilities
                            .map(
                              (f) => UiChip(
                                _facilityDisplayLabel(f),
                                selected: _selectedFacilities.contains(f),
                                onTap: () => _toggleFacility(f),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom CTA bar
              Container(
                padding: const EdgeInsets.fromLTRB(
                  Ui.pagePad,
                  12,
                  Ui.pagePad,
                  16,
                ),
                decoration: const BoxDecoration(
                  color: Ui.canvas,
                  border: Border(top: BorderSide(color: Ui.hairline)),
                ),
                child: UiButton(
                  'Submit for approval',
                  height: 48,
                  busy: _isLoading,
                  onTap: _submitArena,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
