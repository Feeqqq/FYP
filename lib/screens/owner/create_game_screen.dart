import 'package:flutter/material.dart';

import '../../data/field_repository.dart';
import '../../data/match_repository.dart';
import '../../data/supabase_client.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class CreateGameScreen extends StatefulWidget {
  final JomBolaUser user;
  final String fieldId;
  final String fieldName;

  const CreateGameScreen({
    super.key,
    required this.user,
    required this.fieldId,
    required this.fieldName,
  });

  @override
  State<CreateGameScreen> createState() => _CreateGameScreenState();
}

class _CreateGameScreenState extends State<CreateGameScreen> {
  bool _isLoading = false;

  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _priceController = TextEditingController();

  String _selectedFormat = '11v11';
  int _calculatedSlots = 34;
  double _currentPrice = 0.0;

  @override
  void initState() {
    super.initState();
    _priceController.addListener(() {
      setState(() {
        _currentPrice = double.tryParse(_priceController.text) ?? 0.0;
      });
    });
  }

  @override
  void dispose() {
    _dateController.dispose();
    _timeController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _updateFormat(String format) {
    setState(() {
      _selectedFormat = format;
      if (format == '11v11') {
        _calculatedSlots = 34;
      } else if (format == '9v9') {
        _calculatedSlots = 24;
      } else if (format == '5v5') {
        _calculatedSlots = 14;
      }
    });
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Ui.volt,
              onPrimary: Ui.onVolt,
              surface: Ui.surface,
              onSurface: Ui.ink,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        final String day = picked.day.toString().padLeft(2, '0');
        final String month = picked.month.toString().padLeft(2, '0');
        final String year = picked.year.toString().substring(2);
        _dateController.text = '$day/$month/$year';
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Ui.volt,
              onPrimary: Ui.onVolt,
              surface: Ui.surface,
              onSurface: Ui.ink,
            ),
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
            child: child!,
          ),
        );
      },
    );

    if (picked != null) {
      setState(() {
        int hour = picked.hour;
        final String period = hour >= 12 ? 'PM' : 'AM';

        if (hour == 0) {
          hour = 12;
        } else if (hour > 12) {
          hour -= 12;
        }

        final String minute = picked.minute.toString().padLeft(2, '0');
        _timeController.text = '$hour:$minute $period';
      });
    }
  }

  Future<void> _hostGame() async {
    if (_dateController.text.isEmpty ||
        _timeController.text.isEmpty ||
        _priceController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fill in date, time, and price.'),
          backgroundColor: Ui.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final double price = double.parse(_priceController.text.trim());

      // 1. FETCH THE ARENA BLUEPRINT
      final Map<String, dynamic>? fData =
          await FieldRepository.getField(widget.fieldId);

      String fieldLocation = 'LOCATION TBA';
      String mapLink = '';
      List fieldFacilities = [];
      double latitude = 0.0;
      double longitude = 0.0;

      if (fData != null) {
        fieldLocation = fData['location'] ??
            fData['city'] ??
            fData['address'] ??
            fData['area'] ??
            'LOCATION TBA';
        mapLink = fData['mapLink'] ?? '';
        fieldFacilities = fData['facilities'] ?? [];
        latitude = (fData['latitude'] ?? 0.0).toDouble();
        longitude = (fData['longitude'] ?? 0.0).toDouble();
      }

      // Tactical Caps
      Map<String, int> positionCaps = {};
      if (_selectedFormat == '11v11') {
        positionCaps = {
          'ATTACKER': 10,
          'MIDFIELDER': 10,
          'DEFENDER': 10,
          'GOALKEEPER': 4,
        };
      } else if (_selectedFormat == '9v9') {
        positionCaps = {
          'ATTACKER': 6,
          'MIDFIELDER': 8,
          'DEFENDER': 8,
          'GOALKEEPER': 2,
        };
      } else {
        positionCaps = {
          'ATTACKER': 4,
          'MIDFIELDER': 4,
          'DEFENDER': 4,
          'GOALKEEPER': 2,
        };
      }

      // 2. STAMP EVERYTHING ON THE MATCH DOCUMENT
      await MatchRepository.createMatch({
        'fieldId': widget.fieldId,
        'fieldName': widget.fieldName,
        'ownerId': widget.user.uid,
        'location': fieldLocation,
        'mapLink': mapLink,
        'facilities': fieldFacilities,
        'latitude': latitude,
        'longitude': longitude,
        'date': _dateController.text.trim(),
        'time': _timeController.text.trim(),
        'pricePerPlayer': price,
        'matchFormat': _selectedFormat,
        'totalSlots': _calculatedSlots,
        'positionCaps': positionCaps,
        'joinedPlayers': [],
        'checkedInEmails': [],
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Match is live.',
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
    const double jombolaOwnerFee = 1.50;
    final double ownerCutPerPlayer =
        _currentPrice >= jombolaOwnerFee ? _currentPrice - jombolaOwnerFee : 0.0;
    final double potentialRevenue = ownerCutPerPlayer * _calculatedSlots;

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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const UiEyebrow('Create game'),
                          const UiGap(h: 2),
                          UiTitle(widget.fieldName, size: 24),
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
                      // Format selector
                      Text(
                        'Match format',
                        style: Ui.body(
                          size: 12,
                          color: Ui.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const UiGap(h: 6),
                      UiSegmented<String>(
                        options: const ['11v11', '9v9', '5v5'],
                        value: _selectedFormat,
                        labelOf: (v) => v,
                        onChanged: _updateFormat,
                      ),
                      const UiGap(h: 8),
                      Text(
                        '$_calculatedSlots players · ${_getFormatDescription()}',
                        style: Ui.body(size: 12, color: Ui.muted),
                      ),

                      const UiGap(h: 20),

                      // Date & time hairline tap rows
                      Container(
                        decoration: const BoxDecoration(
                          border: Border(
                            top: BorderSide(color: Ui.hairline),
                            bottom: BorderSide(color: Ui.hairline),
                          ),
                        ),
                        child: Column(
                          children: [
                            _buildPickerRow(
                              label: 'Match date',
                              value: _dateController.text,
                              icon: Icons.calendar_today_outlined,
                              showDivider: true,
                              onTap: () => _selectDate(context),
                            ),
                            _buildPickerRow(
                              label: 'Kickoff time',
                              value: _timeController.text,
                              icon: Icons.access_time,
                              showDivider: false,
                              onTap: () => _selectTime(context),
                            ),
                          ],
                        ),
                      ),

                      const UiGap(h: 20),

                      // Price input
                      Text(
                        'Price per player (RM)',
                        style: Ui.body(
                          size: 12,
                          color: Ui.muted,
                          weight: FontWeight.w500,
                        ),
                      ),
                      const UiGap(h: 6),
                      UiField(
                        controller: _priceController,
                        hint: '20.00',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),

                      if (_currentPrice > 0) ...[
                        const UiGap(h: 20),
                        UiCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          child: Column(
                            children: [
                              _buildSummaryRow(
                                'Price per player',
                                'RM ${_currentPrice.toStringAsFixed(2)}',
                              ),
                              _buildSummaryRow(
                                'Platform fee',
                                '- RM ${jombolaOwnerFee.toStringAsFixed(2)}',
                                valueColor: Ui.red,
                              ),
                              _buildSummaryRow(
                                'Net per player',
                                'RM ${ownerCutPerPlayer.toStringAsFixed(2)}',
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Estimated payout ($_calculatedSlots slots)',
                                      style: Ui.body(
                                        size: 13,
                                        color: Ui.ink,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    UiNumber(
                                      'RM ${potentialRevenue.toStringAsFixed(2)}',
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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
                  'Publish match',
                  height: 48,
                  busy: _isLoading,
                  onTap: _hostGame,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _getFormatDescription() {
    if (_selectedFormat == '11v11') {
      return '22 pitch + 12 subs';
    }
    if (_selectedFormat == '9v9') {
      return '18 pitch + 6 subs';
    }
    if (_selectedFormat == '5v5') {
      return '10 pitch + 4 subs';
    }
    return '';
  }

  Widget _buildPickerRow({
    required String label,
    required String value,
    required IconData icon,
    required bool showDivider,
    required VoidCallback onTap,
  }) {
    final bool hasData = value.isNotEmpty;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          border: showDivider
              ? const Border(bottom: BorderSide(color: Ui.hairline))
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: Ui.muted),
            const UiGap(w: 10),
            Expanded(
              child: Text(
                label,
                style: Ui.body(size: 13, color: Ui.muted),
              ),
            ),
            Text(
              hasData ? value : 'Select',
              style: Ui.body(
                size: 13,
                color: hasData ? Ui.ink : Ui.dim,
                weight: hasData ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
            const UiGap(w: 4),
            const Icon(Icons.chevron_right_rounded, size: 18, color: Ui.dim),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    Color valueColor = Ui.ink,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ui.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Ui.body(size: 13, color: Ui.muted)),
          Text(
            value,
            style: Ui.body(
              size: 13,
              color: valueColor,
              weight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
