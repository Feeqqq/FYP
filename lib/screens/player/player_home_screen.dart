import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart'; 
import 'package:latlong2/latlong.dart'; 

import '../../models/user_model.dart';
import '../../data/match_repository.dart';
import '../../data/notification_repository.dart';
import '../../services/authentication_service.dart';
import '../game_details_screen.dart'; 
import '../login_screen.dart'; 

import '../owner/owner_dashboard.dart';           
import 'upgrade_to_owner_screen.dart';  
import '../profile_screen.dart';
import 'stats_screen.dart';
import 'my_bookings_screen.dart';
import 'notifications_screen.dart'; 
import '../owner/map_picker_screen.dart'; 

class PlayerHomeScreen extends StatefulWidget {
  final JomBolaUser user;

  const PlayerHomeScreen({super.key, required this.user});

  @override
  _PlayerHomeScreenState createState() => _PlayerHomeScreenState();
}

class _PlayerHomeScreenState extends State<PlayerHomeScreen> {
  String _dateFilter = "ALL DATES";
  String _formatFilter = "ALL SQUADS";
  int _distanceFilter = 9999; 

  LatLng? _searchCenter; 
  String _locationLabel = "CALIBRATING...";
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _determineLivePosition();
  }

  Future<void> _determineLivePosition() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 5));
      if (!serviceEnabled) {
        _useFallbackLocation("GPS OFFLINE");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 5));
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 8));
        if (permission == LocationPermission.denied) {
          _useFallbackLocation("PERMISSION DENIED");
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _useFallbackLocation("GPS BLOCKED");
        return;
      }

      // Never let a slow/hung GPS (common on web) freeze the feed forever.
      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 8));
      if (mounted) {
        setState(() {
          _searchCenter = LatLng(position.latitude, position.longitude);
          _locationLabel = "PIN LOCATION";
          _isLoadingLocation = false;
        });
      }
    } catch (_) {
      _useFallbackLocation("GPS UNAVAILABLE");
    }
  }

  /// Falls back to a default map centre (Kuala Lumpur) so the match feed still
  /// renders when location is denied or unavailable (e.g. desktop web).
  void _useFallbackLocation(String label) {
    if (!mounted) return;
    setState(() {
      _searchCenter = const LatLng(3.1390, 101.6869);
      _locationLabel = label;
      _isLoadingLocation = false;
    });
  }

  Future<void> _overrideSearchLocation() async {
    LatLng startingPoint = _searchCenter ?? const LatLng(3.1390, 101.6869); 
    final LatLng? selectedLocation = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MapPickerScreen(initialCenter: startingPoint)),
    );

    if (selectedLocation != null) {
      setState(() {
        _searchCenter = selectedLocation;
        _locationLabel = "CUSTOM DROP RADAR";
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("RADAR RECALIBRATED TO NEW TARGET.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black)), backgroundColor: Color(0xFFFFD700)));
    }
  }

  void _resetToLiveLocation() {
    setState(() {
      _isLoadingLocation = true;
      _locationLabel = "RECALIBRATING...";
    });
    _determineLivePosition();
  }

  DateTime? _parseMatchDate(String dateStr) {
    try {
      List<String> dParts = dateStr.split('/');
      if (dParts.length != 3) return null;
      int day = int.parse(dParts[0]);
      int month = int.parse(dParts[1]);
      int year = int.parse(dParts[2]);
      if (year < 100) year += 2000;
      return DateTime(year, month, day);
    } catch (e) { return null; }
  }

  String _getTodayDateString() {
    DateTime now = DateTime.now();
    return "${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year.toString().substring(2)}";
  }

  String _getTomorrowDateString() {
    DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
    return "${tomorrow.day.toString().padLeft(2, '0')}/${tomorrow.month.toString().padLeft(2, '0')}/${tomorrow.year.toString().substring(2)}";
  }

  bool _isThisWeek(String dateStr) {
    DateTime? matchDate = _parseMatchDate(dateStr);
    if (matchDate == null) return false;
    DateTime now = DateTime.now();
    DateTime today = DateTime(now.year, now.month, now.day);
    return (matchDate.isAtSameMomentAs(today) || matchDate.isAfter(today)) && matchDate.isBefore(today.add(const Duration(days: 7)));
  }

  bool _isPastMatch(String dateStr, String timeStr) {
    try {
      DateTime? parsedDate = _parseMatchDate(dateStr);
      if (parsedDate == null) return false;
      int hour = 0; int min = 0;
      timeStr = timeStr.trim().toUpperCase();
      bool isPM = timeStr.contains('PM');
      bool isAM = timeStr.contains('AM');
      timeStr = timeStr.replaceAll('PM', '').replaceAll('AM', '').trim();
      List<String> tParts = timeStr.split(':');
      if (tParts.isNotEmpty) hour = int.parse(tParts[0]);
      if (tParts.length > 1) min = int.parse(tParts[1]);
      if (isPM && hour != 12) hour += 12;
      if (isAM && hour == 12) hour = 0;
      return DateTime.now().isAfter(DateTime(parsedDate.year, parsedDate.month, parsedDate.day, hour, min));
    } catch (e) { return false; }
  }

  Widget _buildNeoDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFFF4F4F0),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero, side: BorderSide(color: Colors.black, width: 4)),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(color: Color(0xFF39B54A), border: Border(bottom: BorderSide(color: Colors.black, width: 4))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.sports_soccer, size: 40, color: Colors.black),
                  const SizedBox(height: 16),
                  Text(widget.user.email.split('@')[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1, color: Colors.black, height: 1.0)),
                  const SizedBox(height: 4),
                  Text(widget.user.email, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            _buildDrawerItem(icon: Icons.person, title: "MY PROFILE", onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(user: widget.user))); }),
            _buildDrawerItem(icon: Icons.bar_chart, title: "MY STATS", onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => StatsScreen(user: widget.user))); }),
            _buildDrawerItem(icon: Icons.history, title: "MY BOOKINGS", onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => MyBookingsScreen(user: widget.user))); }),
            const SizedBox(height: 10),
            const Divider(color: Colors.black, thickness: 2),
            const SizedBox(height: 10),
            if (widget.user.role == 'field_owner')
              _buildDrawerItem(icon: Icons.business_center, title: "SWITCH TO OWNER HQ", onTap: () { Navigator.pop(context); Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => OwnerDashboard(user: widget.user))); })
            else
              _buildDrawerItem(icon: Icons.storefront, title: "PARTNER WITH US", onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => UpgradeToOwnerScreen(user: widget.user))); }),
            const Spacer(),
            const Divider(color: Colors.black, thickness: 4, height: 0),
            GestureDetector(
              onTap: () async {
                await AuthService.signOut();
                if (context.mounted) { Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => LoginScreen()), (route) => false); }
              },
              child: Container(
                color: Colors.redAccent,
                padding: const EdgeInsets.all(24),
                child: const Row(
                  children: [
                    Icon(Icons.logout, color: Colors.black, size: 28),
                    SizedBox(width: 16),
                    Text("LOGOUT", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.black)),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({required IconData icon, required String title, required VoidCallback onTap}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: Icon(icon, color: Colors.black, size: 28),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.black, letterSpacing: -0.5)),
      onTap: onTap,
    );
  }

  void _openFilterSheet(String filterType) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Color(0xFFF4F4F0),
            borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
            border: Border(top: BorderSide(color: Colors.black, width: 4), left: BorderSide(color: Colors.black, width: 4), right: BorderSide(color: Colors.black, width: 4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "SELECT ${filterType == 'DISTANCE' ? 'RADAR RANGE' : filterType == 'DATE' ? 'TIMEFRAME' : 'SQUAD FORMAT'}", 
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, letterSpacing: -1)
              ),
              const SizedBox(height: 24),
              
              if (filterType == 'DISTANCE') ...[
                _buildSheetOption(sheetContext, "ANY DISTANCE", () => setState(() => _distanceFilter = 9999), _distanceFilter == 9999),
                _buildSheetOption(sheetContext, "< 10 KM", () => _handleDistanceSelection(sheetContext, 10), _distanceFilter == 10),
                _buildSheetOption(sheetContext, "< 25 KM", () => _handleDistanceSelection(sheetContext, 25), _distanceFilter == 25),
                _buildSheetOption(sheetContext, "< 50 KM", () => _handleDistanceSelection(sheetContext, 50), _distanceFilter == 50),
              ] else if (filterType == 'DATE') ...[
                _buildSheetOption(sheetContext, "ALL DATES", () => setState(() => _dateFilter = "ALL DATES"), _dateFilter == "ALL DATES"),
                _buildSheetOption(sheetContext, "TODAY", () => setState(() => _dateFilter = "TODAY"), _dateFilter == "TODAY"),
                _buildSheetOption(sheetContext, "TOMORROW", () => setState(() => _dateFilter = "TOMORROW"), _dateFilter == "TOMORROW"),
                _buildSheetOption(sheetContext, "THIS WEEK", () => setState(() => _dateFilter = "THIS WEEK"), _dateFilter == "THIS WEEK"),
              ] else if (filterType == 'FORMAT') ...[
                _buildSheetOption(sheetContext, "ALL SQUADS", () => setState(() => _formatFilter = "ALL SQUADS"), _formatFilter == "ALL SQUADS"),
                _buildSheetOption(sheetContext, "11v11", () => setState(() => _formatFilter = "11v11"), _formatFilter == "11v11"),
                _buildSheetOption(sheetContext, "9v9", () => setState(() => _formatFilter = "9v9"), _formatFilter == "9v9"),
                _buildSheetOption(sheetContext, "5v5", () => setState(() => _formatFilter = "5v5"), _formatFilter == "5v5"),
              ],
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  void _handleDistanceSelection(BuildContext sheetContext, int distanceVal) {
    if (_searchCenter == null && distanceVal != 9999) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("RADAR OFFLINE. ENABLE GPS OR DROP A PIN.", style: TextStyle(fontWeight: FontWeight.w900)), backgroundColor: Colors.redAccent));
      Navigator.pop(sheetContext);
      return;
    }
    setState(() => _distanceFilter = distanceVal);
    Navigator.pop(sheetContext);
  }

  Widget _buildSheetOption(BuildContext sheetContext, String label, VoidCallback onTap, bool isActive) {
    return GestureDetector(
      onTap: () {
        onTap();
        if (label != "< 10 KM" && label != "< 25 KM" && label != "< 50 KM") {
           Navigator.pop(sheetContext); 
        }
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isActive ? Colors.black : Colors.white,
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(12),
          boxShadow: isActive ? [] : const [BoxShadow(color: Colors.black, offset: Offset(4, 4))]
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: isActive ? Colors.white : Colors.black)),
            if (isActive) const Icon(Icons.check_circle, color: Color(0xFF39B54A)),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdownPill(String label, IconData icon, Color activeColor, bool isActive, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isActive ? activeColor : Colors.white,
          border: Border.all(color: Colors.black, width: 3),
          borderRadius: BorderRadius.circular(20),
          boxShadow: isActive ? [] : const [BoxShadow(color: Colors.black, offset: Offset(3, 3))],
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: isActive ? Colors.white : Colors.black),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 0.5, color: isActive ? Colors.white : Colors.black)),
            const SizedBox(width: 4),
            Icon(Icons.keyboard_arrow_down, size: 14, color: isActive ? Colors.white : Colors.black),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F4F0),
      drawer: _buildNeoDrawer(context), 
      appBar: AppBar(
        backgroundColor: const Color(0xFF39B54A), 
        title: const Text("THE FEED.", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 28, color: Colors.black, letterSpacing: -2)),
        elevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: Colors.black, size: 32), 
        actions: [
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: NotificationRepository.watchUnread(widget.user.uid),
            builder: (context, snapshot) {
              int unreadCount = snapshot.hasData ? snapshot.data!.length : 0;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.notifications, color: Colors.black, size: 32),
                      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NotificationsScreen(user: widget.user))),
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        right: 8, top: 12,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                          child: Text(unreadCount > 9 ? '9+' : unreadCount.toString(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                        ),
                      )
                  ],
                ),
              );
            }
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: IconButton(
              icon: const Icon(Icons.local_activity, color: Colors.black, size: 32),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MyBookingsScreen(user: widget.user))),
            ),
          )
        ],
        bottom: PreferredSize(preferredSize: const Size.fromHeight(4.0), child: Container(color: Colors.black, height: 4.0)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 24, 24, 8), 
            child: Text("JOIN A\nMATCH.", style: TextStyle(fontSize: 50, fontWeight: FontWeight.w900, letterSpacing: -3, height: 0.85)),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _overrideSearchLocation,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: _locationLabel.contains("CUSTOM") ? const Color(0xFFFFD700) : Colors.white,
                        border: Border.all(color: Colors.black, width: 3),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(4, 4))],
                      ),
                      child: Row(
                        children: [
                          Icon(_locationLabel.contains("CUSTOM") ? Icons.gps_fixed : Icons.my_location, size: 18, color: Colors.black),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(_locationLabel, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 0.5), overflow: TextOverflow.ellipsis),
                          ),
                          const Icon(Icons.edit_location_alt, size: 16, color: Colors.black54),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_locationLabel.contains("CUSTOM")) ...[
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: _resetToLiveLocation,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black,
                        border: Border.all(color: Colors.black, width: 3),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [BoxShadow(color: Color(0xFF39B54A), offset: Offset(4, 4))],
                      ),
                      child: const Icon(Icons.refresh, color: Colors.white, size: 18),
                    ),
                  )
                ]
              ],
            ),
          ),
          const SizedBox(height: 12),
          
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                _buildDropdownPill(
                  _distanceFilter == 9999 ? "ANY DISTANCE" : "< $_distanceFilter KM", 
                  Icons.radar, 
                  const Color(0xFF4169E1), 
                  _distanceFilter != 9999, 
                  () => _openFilterSheet('DISTANCE')
                ),
                _buildDropdownPill(
                  _dateFilter, 
                  Icons.calendar_month, 
                  Colors.black, 
                  _dateFilter != "ALL DATES", 
                  () => _openFilterSheet('DATE')
                ),
                _buildDropdownPill(
                  _formatFilter, 
                  Icons.groups, 
                  const Color(0xFFFF6B00), 
                  _formatFilter != "ALL SQUADS", 
                  () => _openFilterSheet('FORMAT')
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),

          Expanded(
            child: _isLoadingLocation 
              ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [CircularProgressIndicator(color: Colors.black), SizedBox(height: 16), Text("CALIBRATING RADAR...", style: TextStyle(fontWeight: FontWeight.w900))]))
              : StreamBuilder<List<Map<String, dynamic>>>(
                  stream: MatchRepository.watchAll(newestFirst: false),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return Center(child: Text("ERROR: ${snapshot.error}"));
                    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator(color: Colors.black));

                    var allMatches = snapshot.data ?? [];

                    var filteredMatches = allMatches.where((data) {
                      String matchDate = data['date'] ?? "";
                      String matchTime = data['time'] ?? "";
                      String matchFormat = data['matchFormat'] ?? "";

                      // 🔥 THE SELF-CLEANING FEED LOGIC 🔥
                      // Checks if match is finalized by staff OR if the time has passed
                      bool isEnded = data['isEnded'] ?? false;
                      if (isEnded || _isPastMatch(matchDate, matchTime)) return false;

                      if (_distanceFilter != 9999 && _searchCenter != null) {
                        double matchLat = (data['latitude'] ?? 0.0).toDouble();
                        double matchLng = (data['longitude'] ?? 0.0).toDouble();

                        if (matchLat == 0.0 || matchLng == 0.0) return false;

                        double distanceInMeters = Geolocator.distanceBetween(
                          _searchCenter!.latitude, _searchCenter!.longitude,
                          matchLat, matchLng
                        );
                        
                        double distanceInKm = distanceInMeters / 1000;
                        if (distanceInKm > _distanceFilter) return false; 
                      }

                      bool passesDate = false;
                      if (_dateFilter == "ALL DATES") passesDate = true;
                      else if (_dateFilter == "TODAY") passesDate = matchDate == _getTodayDateString();
                      else if (_dateFilter == "TOMORROW") passesDate = matchDate == _getTomorrowDateString();
                      else if (_dateFilter == "THIS WEEK") passesDate = _isThisWeek(matchDate);
                      if (!passesDate) return false;

                      if (_formatFilter != "ALL SQUADS" && matchFormat != _formatFilter) return false;

                      return true;
                    }).toList();

                    if (filteredMatches.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.satellite_alt, size: 64, color: Colors.black26),
                            const SizedBox(height: 16),
                            const Text("NO MATCHES IN THIS CATEGORY.", style: TextStyle(fontWeight: FontWeight.w900, color: Colors.black26, fontSize: 16)),
                          ],
                        )
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      itemCount: filteredMatches.length,
                      itemBuilder: (context, index) {
                        var match = filteredMatches[index];
                        String matchId = match['id'].toString();

                        String distanceText = "";
                        if (_searchCenter != null && match['latitude'] != null && match['longitude'] != null) {
                          double mLat = (match['latitude'] ?? 0.0).toDouble();
                          double mLng = (match['longitude'] ?? 0.0).toDouble();
                          if (mLat != 0.0 && mLng != 0.0) {
                            double dist = Geolocator.distanceBetween(_searchCenter!.latitude, _searchCenter!.longitude, mLat, mLng) / 1000;
                            distanceText = "${dist.toStringAsFixed(1)} KM AWAY";
                          }
                        }

                        return _buildPlayerMatchCard(context, match, matchId, distanceText);
                      },
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerMatchCard(BuildContext context, Map<String, dynamic> match, String id, String distanceText) {
    List joined = match['joinedPlayers'] ?? [];
    int slots = match['totalSlots'] ?? 10;
    int joinedCount = joined.length;
    bool isFull = joinedCount >= slots;
    bool alreadyJoined = joined.any((p) => p is Map && p['email'] == widget.user.email); 

    String displayLocation = match['location'] ?? match['city'] ?? match['address'] ?? 'LOCATION TBA';
    String kickoffTime = match['time'] ?? 'TBA'; 
    List<dynamic> facilities = match['facilities'] ?? []; 

    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => GameDetailsScreen(matchId: id, user: widget.user)));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 32),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: Colors.black, width: 4),
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(8, 8))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: const BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(15), topRight: Radius.circular(15)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.access_time_filled, color: Color(0xFF39B54A), size: 18),
                      const SizedBox(width: 8),
                      Text("KICKOFF: $kickoffTime", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14, letterSpacing: 1)),
                    ],
                  ),
                  Text(match['date'] ?? "", style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text((match['fieldName'] ?? 'ARENA').toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 28, letterSpacing: -1, height: 1.0)),
                      ),
                      Text("RM ${match['pricePerPlayer'] ?? '0'}", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                    ],
                  ),
                  const SizedBox(height: 8),

                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on, size: 14, color: Colors.black54),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(displayLocation.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black54, fontSize: 11)),
                      ),
                    ],
                  ),
                  
                  if (distanceText.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.radar, size: 14, color: Color(0xFF4169E1)),
                        const SizedBox(width: 4),
                        Text(distanceText, style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF4169E1), fontSize: 11)),
                      ],
                    ),
                  ],

                  const SizedBox(height: 16),

                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _buildMiniBadge(match['matchFormat'] ?? "5V5", Colors.black),
                      ...facilities.map((f) => _buildFacilityBadge(f.toString())).toList(),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
              decoration: BoxDecoration(
                color: alreadyJoined ? const Color(0xFF39B54A) : (isFull ? Colors.black12 : Colors.black),
                border: const Border(top: BorderSide(color: Colors.black, width: 3)),
                borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(16), bottomRight: Radius.circular(16)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    alreadyJoined ? "✓ YOU'RE IN" : (isFull ? "SQUAD FULL" : "SECURE SPOT"),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: -0.5)
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      children: [
                        const Icon(Icons.group, size: 14, color: Colors.black),
                        const SizedBox(width: 6),
                        Text("$joinedCount / $slots", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12, color: Colors.black)),
                      ],
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: color, width: 2), borderRadius: BorderRadius.circular(8)),
      child: Text(text.toUpperCase(), style: TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: color)),
    );
  }

  Widget _buildFacilityBadge(String name) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: const Color(0xFFF4F4F0), border: Border.all(color: Colors.black, width: 2), borderRadius: BorderRadius.circular(4)),
      child: Text(name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 10, color: Colors.black)),
    );
  }
}