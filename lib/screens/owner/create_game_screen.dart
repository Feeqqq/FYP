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

  String _selectedFormat = "11v11";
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
      if (format == "11v11") {
        _calculatedSlots = 34;
      } else if (format == "9v9") {
        _calculatedSlots = 24;
      } else if (format == "5v5") {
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
        String day = picked.day.toString().padLeft(2, '0');
        String month = picked.month.toString().padLeft(2, '0');
        String year = picked.year.toString().substring(2);
        _dateController.text = "$day/$month/$year";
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
        String period = hour >= 12 ? "PM" : "AM";

        if (hour == 0) {
          hour = 12;
        } else if (hour > 12) {
          hour -= 12;
        }

        String minute = picked.minute.toString().padLeft(2, '0');
        _timeController.text = "$hour:$minute $period";
      });
    }
  }

  Future<void> _hostGame() async {
    if (_dateController.text.isEmpty ||
        _timeController.text.isEmpty ||
        _priceController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("FILL ALL PROTOCOLS."),
          backgroundColor: Ui.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      double price = double.parse(_priceController.text.trim());

      // 1. FETCH THE ARENA BLUEPRINT
      Map<String, dynamic>? fData =
          await FieldRepository.getField(widget.fieldId);

      String fieldLocation = "LOCATION TBA";
      String mapLink = "";
      List fieldFacilities = [];
      double latitude = 0.0;
      double longitude = 0.0;

      if (fData != null) {
        fieldLocation = fData['location'] ??
            fData['city'] ??
            fData['address'] ??
            fData['area'] ??
            "LOCATION TBA";
        mapLink = fData['mapLink'] ?? "";
        fieldFacilities = fData['facilities'] ?? [];
        latitude = (fData['latitude'] ?? 0.0).toDouble();
        longitude = (fData['longitude'] ?? 0.0).toDouble();
      }

      // Tactical Caps
      Map<String, int> positionCaps = {};
      if (_selectedFormat == "11v11") {
        positionCaps = {
          'ATTACKER': 10,
          'MIDFIELDER': 10,
          'DEFENDER': 10,
          'GOALKEEPER': 4
        };
      } else if (_selectedFormat == "9v9") {
        positionCaps = {
          'ATTACKER': 6,
          'MIDFIELDER': 8,
          'DEFENDER': 8,
          'GOALKEEPER': 2
        };
      } else {
        positionCaps = {
          'ATTACKER': 4,
          'MIDFIELDER': 4,
          'DEFENDER': 4,
          'GOALKEEPER': 2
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
              "MATCH IS LIVE.",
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
    double jombolaOwnerFee = 1.50;
    double ownerCutPerPlayer =
        _currentPrice >= jombolaOwnerFee ? _currentPrice - jombolaOwnerFee : 0.0;
    double potentialRevenue = ownerCutPerPlayer * _calculatedSlots;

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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const UiEyebrow('HOST BATTLE'),
                          const UiGap(h: 4),
                          UiTitle(widget.fieldName, size: 27),
                        ],
                      ),
                    ),
                  ],
                ),

                const UiGap(h: 26),

                const UiSectionHeader('MATCH FORMAT'),
                const UiGap(h: 12),
                Row(
                  children: [
                    Expanded(
                      child: UiChip(
                        '11v11',
                        selected: _selectedFormat == "11v11",
                        height: 44,
                        onTap: () => _updateFormat("11v11"),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiChip(
                        '9v9',
                        selected: _selectedFormat == "9v9",
                        height: 44,
                        onTap: () => _updateFormat("9v9"),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiChip(
                        '5v5',
                        selected: _selectedFormat == "5v5",
                        height: 44,
                        onTap: () => _updateFormat("5v5"),
                      ),
                    ),
                  ],
                ),
                const UiGap(h: 12),

                UiPanel(
                  child: Column(
                    children: [
                      UiTitle(
                        'TOTAL CAPACITY: $_calculatedSlots PLAYERS',
                        size: 18,
                      ),
                      const UiGap(h: 6),
                      Text(
                        _getFormatDescription(),
                        style: Ui.body(size: 12, color: Ui.muted),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                const UiGap(h: 24),

                Row(
                  children: [
                    Expanded(
                      child: _buildPickerField(
                        hint: _dateController.text.isEmpty
                            ? "SELECT"
                            : _dateController.text,
                        label: "MATCH DATE",
                        icon: Icons.calendar_today_outlined,
                        onTap: () => _selectDate(context),
                      ),
                    ),
                    const UiGap(w: 12),
                    Expanded(
                      child: _buildPickerField(
                        hint: _timeController.text.isEmpty
                            ? "SELECT"
                            : _timeController.text,
                        label: "KICKOFF",
                        icon: Icons.access_time,
                        onTap: () => _selectTime(context),
                      ),
                    ),
                  ],
                ),

                const UiGap(h: 22),

                const UiEyebrow(
                  'PRICE PER PLAYER (RM)',
                  color: Ui.muted,
                ),
                const UiGap(h: 8),
                UiField(
                  controller: _priceController,
                  hint: '20.00',
                  icon: Icons.sell_outlined,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                ),

                const UiGap(h: 28),

                // Owner revenue ticket
                if (_currentPrice > 0) ...[
                  UiCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(
                          child: UiEyebrow(
                            'YOUR ESTIMATED PAYOUT',
                            color: Ui.muted,
                          ),
                        ),
                        const UiGap(h: 10),
                        Center(
                          child: UiNumber(
                            'RM ${potentialRevenue.toStringAsFixed(2)}',
                            size: 46,
                            color: Ui.volt,
                          ),
                        ),
                        const UiGap(h: 14),
                        const Divider(color: Ui.hairline, height: 1),
                        const UiGap(h: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'YOUR SET PRICE:',
                              style: Ui.body(
                                size: 12,
                                color: Ui.muted,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'RM ${_currentPrice.toStringAsFixed(2)}',
                              style: Ui.body(
                                size: 13,
                                color: Ui.ink,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const UiGap(h: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'OWNER PLATFORM FEE:',
                              style: Ui.body(
                                size: 12,
                                color: Ui.muted,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '- RM ${jombolaOwnerFee.toStringAsFixed(2)}',
                              style: Ui.body(
                                size: 13,
                                color: Ui.red,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const UiGap(h: 12),
                        UiPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'YOU TAKE HOME:',
                                style: Ui.body(
                                  size: 11.5,
                                  color: Ui.ink,
                                  weight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                'RM ${ownerCutPerPlayer.toStringAsFixed(2)} / PLAYER',
                                style: Ui.body(
                                  size: 11.5,
                                  color: Ui.volt,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const UiGap(h: 20),
                ],

                UiButton(
                  'DEPLOY MATCH TO FEED',
                  arrow: true,
                  height: 58,
                  busy: _isLoading,
                  onTap: _hostGame,
                ),
                const UiGap(h: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _getFormatDescription() {
    if (_selectedFormat == "11v11") {
      return "22 Pitch Players + 12 Substitutes (6 per team)";
    }
    if (_selectedFormat == "9v9") {
      return "18 Pitch Players + 6 Substitutes (3 per team)";
    }
    if (_selectedFormat == "5v5") {
      return "10 Pitch Players + 4 Substitutes (2 per team)";
    }
    return "";
  }

  Widget _buildPickerField({
    required String hint,
    required String label,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    bool hasData = hint != "SELECT";

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        UiEyebrow(label, color: Ui.muted),
        const UiGap(h: 8),
        Material(
          color: hasData ? Ui.voltDim : Ui.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Ui.rInner),
            side: BorderSide(
              color: hasData ? Ui.volt : Ui.hairline,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 56,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: hasData
                            ? Ui.display(size: 20, color: Ui.volt)
                            : Ui.body(
                                size: 12.5,
                                color: Ui.muted,
                                weight: FontWeight.w700,
                              ),
                      ),
                    ),
                    Icon(
                      icon,
                      color: hasData ? Ui.volt : Ui.muted,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
