import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';

class CreateGameScreen extends StatefulWidget {
  final JomBolaUser user;
  final String fieldId;
  final String fieldName;

  const CreateGameScreen({
    super.key, 
    required this.user, 
    required this.fieldId, 
    required this.fieldName
  });

  @override
  _CreateGameScreenState createState() => _CreateGameScreenState();
}

class _CreateGameScreenState extends State<CreateGameScreen> {
  bool _isLoading = false;
  
  final _dateController = TextEditingController();
  final _timeController = TextEditingController();
  final _priceController = TextEditingController();

  String _selectedFormat = "11v11"; 
  int _calculatedSlots = 34; 
  double _currentPrice = 0.0; // 🔥 THE REAL-TIME PRICE STATE

  @override
  void initState() {
    super.initState();
    // 🔥 LISTEN TO KEYSTROKES TO UPDATE THE MATH IN REAL-TIME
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
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFFF6B00), 
              onPrimary: Colors.white,
              onSurface: Colors.black,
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
            colorScheme: const ColorScheme.light(
              primary: Color(0xFFFF6B00), 
              onPrimary: Colors.white,
              onSurface: Colors.black,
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
        
        if (hour == 0) hour = 12; 
        else if (hour > 12) hour -= 12; 
        
        String minute = picked.minute.toString().padLeft(2, '0');
        _timeController.text = "$hour:$minute $period";
      });
    }
  }

  // 🔥 THE FLAWLESS DATA BRIDGE 🔥
  Future<void> _hostGame() async {
    if (_dateController.text.isEmpty || _timeController.text.isEmpty || _priceController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("FILL ALL PROTOCOLS.")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      double price = double.parse(_priceController.text.trim());

      // 1. FETCH THE ARENA BLUEPRINT
      DocumentSnapshot fieldDoc = await FirebaseFirestore.instance.collection('fields').doc(widget.fieldId).get();
      
      String fieldLocation = "LOCATION TBA";
      String mapLink = ""; 
      List fieldFacilities = [];
      double latitude = 0.0;  
      double longitude = 0.0; 

      if (fieldDoc.exists) {
        var fData = fieldDoc.data() as Map<String, dynamic>;
        fieldLocation = fData['location'] ?? fData['city'] ?? fData['address'] ?? fData['area'] ?? "LOCATION TBA";
        mapLink = fData['mapLink'] ?? ""; 
        fieldFacilities = fData['facilities'] ?? [];
        
        // 🔥 EXTRACT THE RAW MATH COORDINATES
        latitude = (fData['latitude'] ?? 0.0).toDouble();
        longitude = (fData['longitude'] ?? 0.0).toDouble();
      }

      // Tactical Caps
      Map<String, int> positionCaps = {};
      if (_selectedFormat == "11v11") {
        positionCaps = {'ATTACKER': 10, 'MIDFIELDER': 10, 'DEFENDER': 10, 'GOALKEEPER': 4};
      } else if (_selectedFormat == "9v9") {
        positionCaps = {'ATTACKER': 6, 'MIDFIELDER': 8, 'DEFENDER': 8, 'GOALKEEPER': 2};
      } else { 
        positionCaps = {'ATTACKER': 4, 'MIDFIELDER': 4, 'DEFENDER': 4, 'GOALKEEPER': 2};
      }

      // 2. STAMP EVERYTHING ON THE MATCH DOCUMENT
      await FirebaseFirestore.instance.collection('matches').add({
        'fieldId': widget.fieldId,
        'fieldName': widget.fieldName,
        'ownerId': widget.user.uid,
        
        // Context
        'location': fieldLocation,
        'mapLink': mapLink, 
        'facilities': fieldFacilities,
        
        // THE RADAR TARGETING COORDINATES
        'latitude': latitude,
        'longitude': longitude,
        
        // Logistics
        'date': _dateController.text.trim(),
        'time': _timeController.text.trim(),
        'pricePerPlayer': price,
        'matchFormat': _selectedFormat, 
        'totalSlots': _calculatedSlots,
        'positionCaps': positionCaps, 
        'joinedPlayers': [],
        'checkedInEmails': [],
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("MATCH IS LIVE.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Color(0xFF39B54A)));
        Navigator.pop(context);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 🔥 THE OWNER-ONLY MATH ENGINE
    double jombolaOwnerFee = 1.50;
    
    // Calculate Owner Cut
    double ownerCutPerPlayer = _currentPrice >= jombolaOwnerFee ? _currentPrice - jombolaOwnerFee : 0.0; 
    double potentialRevenue = ownerCutPerPlayer * _calculatedSlots;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text("HOST BATTLE.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: const Color(0xFFFF6B00), height: 4.0)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.fieldName.toUpperCase(), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -1, height: 1.0, color: Colors.black)),
            const SizedBox(height: 32),

            const Text("MATCH FORMAT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _buildFormatButton("11v11")),
                const SizedBox(width: 12),
                Expanded(child: _buildFormatButton("9v9")),
                const SizedBox(width: 12),
                Expanded(child: _buildFormatButton("5v5")),
              ],
            ),
            const SizedBox(height: 12),
            
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.black12, border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(8)),
              child: Column(
                children: [
                  Text("TOTAL CAPACITY: $_calculatedSlots PLAYERS", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: Colors.black)),
                  const SizedBox(height: 4),
                  Text(_getFormatDescription(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54), textAlign: TextAlign.center),
                ],
              ),
            ),
            
            const SizedBox(height: 32),

            Row(
              children: [
                Expanded(child: _buildPickerField(
                  hint: _dateController.text.isEmpty ? "SELECT" : _dateController.text, 
                  label: "MATCH DATE", 
                  icon: Icons.calendar_today, 
                  onTap: () => _selectDate(context)
                )),
                const SizedBox(width: 16),
                Expanded(child: _buildPickerField(
                  hint: _timeController.text.isEmpty ? "SELECT" : _timeController.text, 
                  label: "KICKOFF", 
                  icon: Icons.access_time, 
                  onTap: () => _selectTime(context)
                )),
              ],
            ),
            const SizedBox(height: 24),
            
            _buildInputField(controller: _priceController, hint: "20.00", label: "PRICE PER PLAYER (RM)", isNumber: true),

            const SizedBox(height: 48),

            // 🔥 THE OWNER-ONLY REVENUE TICKET
            if (_currentPrice > 0) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: Colors.black, width: 4),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
                ),
                child: Column(
                  children: [
                    const Text("YOUR ESTIMATED PAYOUT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54, letterSpacing: 1)),
                    const SizedBox(height: 12),
                    
                    // The massive green number (Net Profit)
                    Text(
                      "RM ${potentialRevenue.toStringAsFixed(2)}", 
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 40, color: Color(0xFF39B54A), letterSpacing: -1, height: 1.0)
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.black, thickness: 2),
                    const SizedBox(height: 16),
                    
                    // The Transparent Breakdown
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("YOUR SET PRICE:", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54)),
                        Text("RM ${_currentPrice.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.black54)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("OWNER PLATFORM FEE:", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black87)),
                        Text("- RM ${jombolaOwnerFee.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: Colors.redAccent)), 
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: const Color(0xFFF4F4F0), borderRadius: BorderRadius.circular(6), border: Border.all(color: Colors.black12, width: 2)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("YOU TAKE HOME:", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black)),
                          Text("RM ${ownerCutPerPlayer.toStringAsFixed(2)} / PLAYER", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Color(0xFF39B54A))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],

            _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.black))
              : GestureDetector(
                  onTap: _hostGame,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6B00),
                      border: Border.all(color: Colors.black, width: 4),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(6, 6))],
                    ),
                    alignment: Alignment.center,
                    child: const Text("DEPLOY MATCH TO FEED", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black)),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  // =====================================
  // HELPER WIDGETS
  // =====================================

  Widget _buildFormatButton(String format) {
    bool isSelected = _selectedFormat == format;

    return GestureDetector(
      onTap: () => _updateFormat(format),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.black : Colors.white,
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(8),
          boxShadow: isSelected ? [] : const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
        ),
        alignment: Alignment.center,
        child: Text(format, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: isSelected ? Colors.white : Colors.black)),
      ),
    );
  }

  String _getFormatDescription() {
    if (_selectedFormat == "11v11") return "22 Pitch Players + 12 Substitutes (6 per team)";
    if (_selectedFormat == "9v9") return "18 Pitch Players + 6 Substitutes (3 per team)";
    if (_selectedFormat == "5v5") return "10 Pitch Players + 4 Substitutes (2 per team)";
    return "";
  }

  Widget _buildPickerField({required String hint, required String label, required IconData icon, required VoidCallback onTap}) {
    bool hasData = hint != "SELECT"; 

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: hasData ? Colors.black : Colors.white, 
              border: Border.all(color: Colors.black, width: 3),
              borderRadius: BorderRadius.circular(8),
              boxShadow: hasData ? [] : const [BoxShadow(color: Colors.black, offset: Offset(4, 4))], 
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  hint, 
                  style: TextStyle(
                    fontWeight: FontWeight.w900, 
                    fontSize: 16, 
                    color: hasData ? Colors.white : Colors.black38 
                  )
                ),
                Icon(icon, color: hasData ? const Color(0xFFFF6B00) : Colors.black, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInputField({required TextEditingController controller, required String hint, required String label, bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: Colors.black, width: 3),
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextField(
            controller: controller,
            keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            decoration: InputDecoration(hintText: hint, hintStyle: const TextStyle(color: Colors.black26), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
          ),
        ),
      ],
    );
  }
}