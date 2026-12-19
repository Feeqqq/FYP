import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../data/match_repository.dart';
import '../../data/notification_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
import '../game_details_screen.dart';
import '../login_screen.dart';
import '../owner/map_picker_screen.dart';
import '../owner/owner_dashboard.dart';
import '../profile_screen.dart';
import 'my_bookings_screen.dart';
import 'notifications_screen.dart';
import 'stats_screen.dart';
import 'upgrade_to_owner_screen.dart';

class PlayerHomeScreen extends StatefulWidget {
  final JomBolaUser user;

  const PlayerHomeScreen({super.key, required this.user});

  @override
  _PlayerHomeScreenState createState() => _PlayerHomeScreenState();
}

class _PlayerHomeScreenState extends State<PlayerHomeScreen> {
  static const _months = [
    'JAN',
    'FEB',
    'MAR',
    'APR',
    'MAY',
    'JUN',
    'JUL',
    'AUG',
    'SEP',
    'OCT',
    'NOV',
    'DEC',
  ];
  static const _weekdays = [
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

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
      MaterialPageRoute(
          builder: (_) => MapPickerScreen(initialCenter: startingPoint)),
    );

    if (selectedLocation != null && mounted) {
      setState(() {
        _searchCenter = selectedLocation;
        _locationLabel = "CUSTOM DROP RADAR";
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "RADAR RECALIBRATED TO NEW TARGET.",
            style: Volt.body(
              size: 12.5,
              color: Volt.onVolt,
              weight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          backgroundColor: Volt.volt,
        ),
      );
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
    } catch (e) {
      return null;
    }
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
    return (matchDate.isAtSameMomentAs(today) || matchDate.isAfter(today)) &&
        matchDate.isBefore(today.add(const Duration(days: 7)));
  }

  bool _isPastMatch(String dateStr, String timeStr) {
    try {
      DateTime? parsedDate = _parseMatchDate(dateStr);
      if (parsedDate == null) return false;
      int hour = 0;
      int min = 0;
      timeStr = timeStr.trim().toUpperCase();
      bool isPM = timeStr.contains('PM');
      bool isAM = timeStr.contains('AM');
      timeStr = timeStr.replaceAll('PM', '').replaceAll('AM', '').trim();
      List<String> tParts = timeStr.split(':');
      if (tParts.isNotEmpty) hour = int.parse(tParts[0]);
      if (tParts.length > 1) min = int.parse(tParts[1]);
      if (isPM && hour != 12) hour += 12;
      if (isAM && hour == 12) hour = 0;
      return DateTime.now().isAfter(
          DateTime(parsedDate.year, parsedDate.month, parsedDate.day, hour, min));
    } catch (e) {
      return false;
    }
  }

  String _playerName() {
    final name = widget.user.displayName?.trim();
    if (name != null && name.isNotEmpty) return name.toUpperCase();
    return widget.user.email.split('@')[0].toUpperCase();
  }

  String _playerInitial() {
    final name = _playerName();
    return name.isNotEmpty ? name[0] : 'P';
  }

  Widget _buildVoltDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Volt.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(Volt.rCard)),
        side: BorderSide(color: Volt.hairline),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              VoltCard(
                watermark: 'JB',
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VoltAvatar(_playerInitial(), size: 48, color: Volt.volt),
                    const VoltGap(h: 16),
                    VoltEyebrow(
                      widget.user.role == 'field_owner' ? 'FIELD OWNER' : 'PLAYER',
                    ),
                    const VoltGap(h: 6),
                    VoltTitle(_playerName(), size: 28),
                    const VoltGap(h: 4),
                    Text(
                      widget.user.email,
                      style: Volt.body(size: 12, color: Volt.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const VoltGap(h: 20),
              _buildDrawerItem(
                icon: Icons.person_outline,
                title: "MY PROFILE",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ProfileScreen(user: widget.user)),
                  );
                },
              ),
              _buildDrawerItem(
                icon: Icons.bar_chart_rounded,
                title: "MY STATS",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => StatsScreen(user: widget.user)),
                  );
                },
              ),
              _buildDrawerItem(
                icon: Icons.calendar_today_outlined,
                title: "MY BOOKINGS",
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => MyBookingsScreen(user: widget.user)),
                  );
                },
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(color: Volt.hairline, height: 1),
              ),
              if (widget.user.role == 'field_owner')
                _buildDrawerItem(
                  icon: Icons.business_center_outlined,
                  title: "SWITCH TO OWNER HQ",
                  accent: Volt.heatTint,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(
                          builder: (_) => OwnerDashboard(user: widget.user)),
                    );
                  },
                )
              else
                _buildDrawerItem(
                  icon: Icons.storefront_outlined,
                  title: "PARTNER WITH US",
                  accent: Volt.volt,
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              UpgradeToOwnerScreen(user: widget.user)),
                    );
                  },
                ),
              const Spacer(),
              VoltButton(
                "LOGOUT",
                variant: VoltButtonVariant.ghost,
                height: 50,
                onTap: () async {
                  await AuthService.signOut();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color? accent,
  }) {
    final color = accent ?? Volt.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(Volt.rInner),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Icon(icon, color: color, size: 20),
                const VoltGap(w: 14),
                Expanded(
                  child: Text(
                    title,
                    style: Volt.display(size: 19, color: color, height: 1.0),
                  ),
                ),
                const Icon(Icons.chevron_right, color: Volt.muted, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openFilterSheet(String filterType) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Volt.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Volt.rCard)),
      ),
      builder: (BuildContext sheetContext) {
        final title = filterType == 'DISTANCE'
            ? 'RADAR RANGE'
            : filterType == 'DATE'
                ? 'TIMEFRAME'
                : 'SQUAD FORMAT';

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const VoltEyebrow('FILTER FEED'),
                const VoltGap(h: 6),
                VoltTitle(title, size: 30),
                const VoltGap(h: 20),
                if (filterType == 'DISTANCE') ...[
                  _buildSheetOption(
                      sheetContext,
                      "ANY DISTANCE",
                      () => setState(() => _distanceFilter = 9999),
                      _distanceFilter == 9999),
                  _buildSheetOption(
                      sheetContext,
                      "< 10 KM",
                      () => _handleDistanceSelection(sheetContext, 10),
                      _distanceFilter == 10),
                  _buildSheetOption(
                      sheetContext,
                      "< 25 KM",
                      () => _handleDistanceSelection(sheetContext, 25),
                      _distanceFilter == 25),
                  _buildSheetOption(
                      sheetContext,
                      "< 50 KM",
                      () => _handleDistanceSelection(sheetContext, 50),
                      _distanceFilter == 50),
                ] else if (filterType == 'DATE') ...[
                  _buildSheetOption(
                      sheetContext,
                      "ALL DATES",
                      () => setState(() => _dateFilter = "ALL DATES"),
                      _dateFilter == "ALL DATES"),
                  _buildSheetOption(
                      sheetContext,
                      "TODAY",
                      () => setState(() => _dateFilter = "TODAY"),
                      _dateFilter == "TODAY"),
                  _buildSheetOption(
                      sheetContext,
                      "TOMORROW",
                      () => setState(() => _dateFilter = "TOMORROW"),
                      _dateFilter == "TOMORROW"),
                  _buildSheetOption(
                      sheetContext,
                      "THIS WEEK",
                      () => setState(() => _dateFilter = "THIS WEEK"),
                      _dateFilter == "THIS WEEK"),
                ] else if (filterType == 'FORMAT') ...[
                  _buildSheetOption(
                      sheetContext,
                      "ALL SQUADS",
                      () => setState(() => _formatFilter = "ALL SQUADS"),
                      _formatFilter == "ALL SQUADS"),
                  _buildSheetOption(
                      sheetContext,
                      "11v11",
                      () => setState(() => _formatFilter = "11v11"),
                      _formatFilter == "11v11"),
                  _buildSheetOption(
                      sheetContext,
                      "9v9",
                      () => setState(() => _formatFilter = "9v9"),
                      _formatFilter == "9v9"),
                  _buildSheetOption(
                      sheetContext,
                      "5v5",
                      () => setState(() => _formatFilter = "5v5"),
                      _formatFilter == "5v5"),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleDistanceSelection(BuildContext sheetContext, int distanceVal) {
    if (_searchCenter == null && distanceVal != 9999) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "RADAR OFFLINE. ENABLE GPS OR DROP A PIN.",
            style: Volt.body(
                size: 12.5, color: Volt.ink, weight: FontWeight.w800),
          ),
          backgroundColor: Volt.red,
        ),
      );
      Navigator.pop(sheetContext);
      return;
    }
    setState(() => _distanceFilter = distanceVal);
    Navigator.pop(sheetContext);
  }

  Widget _buildSheetOption(
    BuildContext sheetContext,
    String label,
    VoidCallback onTap,
    bool isActive,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isActive ? Volt.voltDim : Volt.surface2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Volt.rInner),
          side: BorderSide(color: isActive ? Volt.volt : Volt.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            onTap();
            if (label != "< 10 KM" && label != "< 25 KM" && label != "< 50 KM") {
              Navigator.pop(sheetContext);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label.toUpperCase(),
                  style: Volt.body(
                    size: 13,
                    weight: FontWeight.w800,
                    letterSpacing: 1.0,
                    color: isActive ? Volt.volt : Volt.ink,
                  ),
                ),
                if (isActive)
                  const Icon(Icons.check_circle, color: Volt.volt, size: 20)
                else
                  const Icon(Icons.circle_outlined, color: Volt.muted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCustomLoc = _locationLabel.contains("CUSTOM");

    return Scaffold(
      backgroundColor: Volt.canvas,
      drawer: _buildVoltDrawer(context),
      body: VoltBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Volt.pagePad, 12, Volt.pagePad, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          VoltEyebrow('PLAYER · ${_playerName()}'),
                          const VoltGap(h: 4),
                          const VoltTitle('THE FEED', size: 38),
                        ],
                      ),
                    ),
                    Row(
                      children: [
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream:
                              NotificationRepository.watchUnread(widget.user.uid),
                          builder: (context, snapshot) {
                            final unreadCount =
                                snapshot.hasData ? snapshot.data!.length : 0;
                            final badge = unreadCount > 0
                                ? (unreadCount > 9 ? '9+' : '$unreadCount')
                                : null;
                            return VoltIconButton(
                              Icons.notifications_none,
                              badge: badge,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      NotificationsScreen(user: widget.user),
                                ),
                              ),
                            );
                          },
                        ),
                        const VoltGap(w: 10),
                        Builder(
                          builder: (drawerCtx) => GestureDetector(
                            onTap: () => Scaffold.of(drawerCtx).openDrawer(),
                            child: VoltAvatar(
                              _playerInitial(),
                              size: 42,
                              color: Volt.volt,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ---- Location Pill ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Volt.pagePad, 14, Volt.pagePad, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _overrideSearchLocation,
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: Volt.surface,
                            borderRadius: BorderRadius.circular(Volt.rPill),
                            border: Border.all(
                              color: isCustomLoc ? Volt.volt : Volt.hairline,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: isCustomLoc ? Volt.volt : Volt.heat,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: isCustomLoc
                                          ? Volt.voltDim
                                          : Volt.heatDim,
                                      spreadRadius: 3,
                                    ),
                                  ],
                                ),
                              ),
                              const VoltGap(w: 10),
                              Expanded(
                                child: Text(
                                  'KUALA LUMPUR · $_locationLabel',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Volt.body(
                                    size: 10.5,
                                    weight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                    color: isCustomLoc ? Volt.volt : Volt.ink,
                                  ),
                                ),
                              ),
                              const VoltGap(w: 8),
                              Text(
                                'CHANGE',
                                style: Volt.body(
                                  size: 9.5,
                                  weight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: Volt.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (isCustomLoc) ...[
                      const VoltGap(w: 8),
                      VoltIconButton(
                        Icons.my_location,
                        size: 44,
                        onTap: _resetToLiveLocation,
                      ),
                    ],
                  ],
                ),
              ),

              // ---- Filter Chips ----
              const VoltGap(h: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Volt.pagePad),
                child: Row(
                  children: [
                    VoltChip(
                      _dateFilter,
                      selected: _dateFilter != "ALL DATES",
                      onTap: () => _openFilterSheet('DATE'),
                    ),
                    const VoltGap(w: 8),
                    VoltChip(
                      _formatFilter,
                      selected: _formatFilter != "ALL SQUADS",
                      onTap: () => _openFilterSheet('FORMAT'),
                    ),
                    const VoltGap(w: 8),
                    VoltChip(
                      _distanceFilter == 9999
                          ? "ANY DISTANCE"
                          : "< $_distanceFilter KM",
                      selected: _distanceFilter != 9999,
                      onTap: () => _openFilterSheet('DISTANCE'),
                    ),
                    const VoltGap(w: 8),
                    VoltChip(
                      "5V5",
                      selected: _formatFilter == "5v5",
                      onTap: () => setState(() {
                        _formatFilter = _formatFilter == "5v5" ? "ALL SQUADS" : "5v5";
                      }),
                    ),
                  ],
                ),
              ),

              const VoltGap(h: 14),

              // ---- Match Feed ----
              Expanded(
                child: _isLoadingLocation
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircularProgressIndicator(color: Volt.volt),
                            const VoltGap(h: 16),
                            Text(
                              "CALIBRATING RADAR...",
                              style: Volt.eyebrow(color: Volt.muted),
                            ),
                          ],
                        ),
                      )
                    : StreamBuilder<List<Map<String, dynamic>>>(
                        stream: MatchRepository.watchAll(newestFirst: false),
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return Center(
                              child: Text(
                                "ERROR: ${snapshot.error}",
                                style: Volt.body(color: Volt.red),
                              ),
                            );
                          }
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(color: Volt.volt),
                            );
                          }

                          var allMatches = snapshot.data ?? [];

                          var filteredMatches = allMatches.where((data) {
                            String matchDate = data['date'] ?? "";
                            String matchTime = data['time'] ?? "";
                            String matchFormat = data['matchFormat'] ?? "";

                            bool isEnded = data['isEnded'] ?? false;
                            if (isEnded || _isPastMatch(matchDate, matchTime)) {
                              return false;
                            }

                            if (_distanceFilter != 9999 &&
                                _searchCenter != null) {
                              double matchLat =
                                  (data['latitude'] ?? 0.0).toDouble();
                              double matchLng =
                                  (data['longitude'] ?? 0.0).toDouble();

                              if (matchLat == 0.0 || matchLng == 0.0) {
                                return false;
                              }

                              double distanceInMeters =
                                  Geolocator.distanceBetween(
                                _searchCenter!.latitude,
                                _searchCenter!.longitude,
                                matchLat,
                                matchLng,
                              );

                              double distanceInKm = distanceInMeters / 1000;
                              if (distanceInKm > _distanceFilter) return false;
                            }

                            bool passesDate = false;
                            if (_dateFilter == "ALL DATES") {
                              passesDate = true;
                            } else if (_dateFilter == "TODAY") {
                              passesDate = matchDate == _getTodayDateString();
                            } else if (_dateFilter == "TOMORROW") {
                              passesDate =
                                  matchDate == _getTomorrowDateString();
                            } else if (_dateFilter == "THIS WEEK") {
                              passesDate = _isThisWeek(matchDate);
                            }
                            if (!passesDate) return false;

                            if (_formatFilter != "ALL SQUADS" &&
                                matchFormat != _formatFilter) {
                              return false;
                            }

                            return true;
                          }).toList();

                          if (filteredMatches.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(Volt.pagePad),
                                child: VoltPanel(
                                  padding: const EdgeInsets.all(28),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.satellite_alt,
                                        size: 48,
                                        color: Volt.muted,
                                      ),
                                      const VoltGap(h: 14),
                                      const VoltTitle(
                                        "NO MATCHES IN THIS CATEGORY.",
                                        size: 22,
                                        align: TextAlign.center,
                                      ),
                                      const VoltGap(h: 6),
                                      Text(
                                        "Adjust your date, squad format, or radar range filters.",
                                        textAlign: TextAlign.center,
                                        style: Volt.body(
                                          size: 12.5,
                                          color: Volt.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }

                          return ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                                Volt.pagePad, 4, Volt.pagePad, 8),
                            itemCount: filteredMatches.length,
                            itemBuilder: (context, index) {
                              var match = filteredMatches[index];
                              String matchId = match['id'].toString();

                              String distanceText = "";
                              if (_searchCenter != null &&
                                  match['latitude'] != null &&
                                  match['longitude'] != null) {
                                double mLat =
                                    (match['latitude'] ?? 0.0).toDouble();
                                double mLng =
                                    (match['longitude'] ?? 0.0).toDouble();
                                if (mLat != 0.0 && mLng != 0.0) {
                                  double dist = Geolocator.distanceBetween(
                                        _searchCenter!.latitude,
                                        _searchCenter!.longitude,
                                        mLat,
                                        mLng,
                                      ) /
                                      1000;
                                  distanceText =
                                      "${dist.toStringAsFixed(1)} KM";
                                }
                              }

                              if (index == 0) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 13),
                                  child: _buildFeaturedMatchCard(
                                    context,
                                    match,
                                    matchId,
                                    distanceText,
                                  ),
                                );
                              }
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 11),
                                child: _buildCompactMatchCard(
                                  context,
                                  match,
                                  matchId,
                                  distanceText,
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),

              // ---- Bottom Dock ----
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: VoltDock(
                  currentIndex: 0,
                  items: [
                    const VoltDockItem(Icons.bolt, 'Feed'),
                    VoltDockItem(
                      Icons.calendar_today_outlined,
                      'Bookings',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MyBookingsScreen(user: widget.user),
                        ),
                      ),
                    ),
                    VoltDockItem(
                      Icons.bar_chart_rounded,
                      'Stats',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => StatsScreen(user: widget.user),
                        ),
                      ),
                    ),
                    VoltDockItem(
                      Icons.person_outline,
                      'Me',
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(user: widget.user),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatPrice(dynamic raw) {
    if (raw == null) return '0';
    final d = raw is num ? raw.toDouble() : double.tryParse(raw.toString());
    if (d == null) return raw.toString();
    return d == d.roundToDouble() ? d.toInt().toString() : d.toStringAsFixed(2);
  }

  String _playerAvatarInitial(dynamic p) {
    if (p is Map) {
      final raw = (p['name'] ?? p['email'] ?? 'P').toString().trim();
      return raw.isNotEmpty ? raw[0].toUpperCase() : 'P';
    }
    if (p is String && p.trim().isNotEmpty) return p.trim()[0].toUpperCase();
    return 'P';
  }

  Widget _buildFeaturedMatchCard(
    BuildContext context,
    Map<String, dynamic> match,
    String id,
    String distanceText,
  ) {
    List joined = match['joinedPlayers'] ?? [];
    int slots = match['totalSlots'] ?? 10;
    int joinedCount = joined.length;
    int slotsLeft = (slots - joinedCount).clamp(0, slots);
    bool isFull = joinedCount >= slots;
    bool alreadyJoined = joined.any(
      (p) => p is Map && p['email'] == widget.user.email,
    );

    String fieldName = (match['fieldName'] ?? 'ARENA').toString();
    String displayLocation =
        (match['location'] ?? match['city'] ?? match['address'] ?? 'LOCATION TBA')
            .toString();
    String kickoffTime = (match['time'] ?? 'TBA').toString();
    String matchFormat = (match['matchFormat'] ?? '5V5').toString().toUpperCase();
    String price = _formatPrice(match['pricePerPlayer']);
    List<dynamic> facilities = match['facilities'] ?? [];

    final parsedDate = _parseMatchDate((match['date'] ?? '').toString());
    final dayStr = parsedDate != null
        ? parsedDate.day.toString().padLeft(2, '0')
        : (match['date'] ?? 'TBA').toString();
    final monthStr = parsedDate != null ? _months[parsedDate.month - 1] : '';
    final weekdayStr =
        parsedDate != null ? _weekdays[parsedDate.weekday - 1] : '';

    final metaParts = <String>[
      displayLocation.toUpperCase(),
      if (distanceText.isNotEmpty) distanceText,
      ...facilities.take(2).map((f) => f.toString().toUpperCase()),
    ];

    final avatarColors = [Volt.volt, Volt.heatTint, Volt.squadBlueTint];
    final previewPlayers = joined.take(3).toList();

    void openDetails() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GameDetailsScreen(matchId: id, user: widget.user),
        ),
      );
    }

    return VoltCard(
      watermark: matchFormat,
      onTap: openDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      VoltNumber(dayStr, size: 34, color: Volt.ink),
                      if (monthStr.isNotEmpty) ...[
                        const VoltGap(w: 6),
                        VoltNumber(monthStr, size: 34, color: Volt.volt),
                      ],
                    ],
                  ),
                  const VoltGap(h: 4),
                  RichText(
                    text: TextSpan(
                      style: Volt.body(
                        size: 10,
                        color: Volt.muted,
                        weight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                      children: [
                        if (weekdayStr.isNotEmpty)
                          TextSpan(text: '$weekdayStr · '),
                        TextSpan(
                          text: kickoffTime.toUpperCase(),
                          style: const TextStyle(color: Volt.volt),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      VoltNumber('RM$price', size: 34, color: Volt.volt),
                      const VoltGap(w: 3),
                      Text(
                        '/TICKET',
                        style: Volt.body(
                          size: 10.5,
                          color: Volt.ink.withValues(alpha: 0.7),
                          weight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                  const VoltGap(h: 4),
                  Text(
                    matchFormat,
                    style: Volt.body(
                      size: 9,
                      color: Volt.muted,
                      weight: FontWeight.w800,
                      letterSpacing: 1.8,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const VoltGap(h: 14),
          VoltTitle(fieldName, size: 27),
          const VoltGap(h: 4),
          Text(
            metaParts.join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Volt.body(
              size: 10.5,
              color: Volt.muted,
              weight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
          const VoltGap(h: 16),
          VoltProgress(slots > 0 ? joinedCount / slots : 0),
          const VoltGap(h: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SizedBox(
                height: 34,
                width: (previewPlayers.length + (isFull ? 0 : 1)) * 24.0 + 12,
                child: Stack(
                  children: [
                    for (int i = 0; i < previewPlayers.length; i++)
                      Positioned(
                        left: i * 24.0,
                        child: VoltAvatar(
                          _playerAvatarInitial(previewPlayers[i]),
                          color: avatarColors[i % avatarColors.length],
                        ),
                      ),
                    if (!isFull)
                      Positioned(
                        left: previewPlayers.length * 24.0,
                        child: const VoltAvatar('+', ghost: true),
                      ),
                  ],
                ),
              ),
              RichText(
                text: TextSpan(
                  style: Volt.body(
                    size: 9.5,
                    color: Volt.muted,
                    weight: FontWeight.w800,
                    letterSpacing: 1.3,
                  ),
                  children: [
                    TextSpan(
                      text: '$joinedCount',
                      style: const TextStyle(color: Volt.ink),
                    ),
                    const TextSpan(text: ' JOINED · '),
                    TextSpan(
                      text: '$slotsLeft',
                      style: const TextStyle(color: Volt.ink),
                    ),
                    const TextSpan(text: ' SLOTS LEFT'),
                  ],
                ),
              ),
            ],
          ),
          const VoltGap(h: 16),
          Row(
            children: [
              Expanded(
                child: VoltButton(
                  alreadyJoined
                      ? "YOU'RE IN"
                      : (isFull ? "SQUAD FULL" : "JOIN MATCH"),
                  arrow: !alreadyJoined && !isFull,
                  height: 46,
                  variant: alreadyJoined
                      ? VoltButtonVariant.dark
                      : (isFull
                          ? VoltButtonVariant.ghost
                          : VoltButtonVariant.primary),
                  onTap: openDetails,
                ),
              ),
              const VoltGap(w: 10),
              VoltIconButton(
                Icons.location_on_outlined,
                size: 46,
                onTap: openDetails,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactMatchCard(
    BuildContext context,
    Map<String, dynamic> match,
    String id,
    String distanceText,
  ) {
    List joined = match['joinedPlayers'] ?? [];
    int slots = match['totalSlots'] ?? 10;
    int joinedCount = joined.length;
    int slotsLeft = (slots - joinedCount).clamp(0, slots);
    bool isFull = joinedCount >= slots;
    bool alreadyJoined = joined.any(
      (p) => p is Map && p['email'] == widget.user.email,
    );

    String fieldName = (match['fieldName'] ?? 'ARENA').toString();
    String kickoffTime = (match['time'] ?? 'TBA').toString();
    String matchFormat = (match['matchFormat'] ?? '5V5').toString().toUpperCase();
    String price = _formatPrice(match['pricePerPlayer']);

    final parsedDate = _parseMatchDate((match['date'] ?? '').toString());
    final dayStr = parsedDate != null
        ? parsedDate.day.toString().padLeft(2, '0')
        : '--';
    final monthStr = parsedDate != null ? _months[parsedDate.month - 1] : '';
    final weekdayStr =
        parsedDate != null ? _weekdays[parsedDate.weekday - 1] : '';

    final metaParts = <String>[
      if (weekdayStr.isNotEmpty) weekdayStr,
      kickoffTime.toUpperCase(),
      matchFormat,
      if (distanceText.isNotEmpty) distanceText,
    ];

    return Material(
      color: Volt.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Volt.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => GameDetailsScreen(matchId: id, user: widget.user),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: Column(
                  children: [
                    VoltNumber(dayStr, size: 26, color: Volt.ink),
                    const VoltGap(h: 2),
                    Text(
                      monthStr.isNotEmpty ? monthStr : 'TBA',
                      style: Volt.body(
                        size: 9,
                        color: Volt.muted,
                        weight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const VoltGap(w: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    VoltTitle(fieldName, size: 19, maxLines: 1),
                    const VoltGap(h: 3),
                    Text(
                      metaParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Volt.body(
                        size: 10,
                        color: Volt.muted,
                        weight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ],
                ),
              ),
              const VoltGap(w: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  VoltNumber('RM$price', size: 23, color: Volt.volt),
                  const VoltGap(h: 4),
                  if (alreadyJoined)
                    const VoltTag("IN", tone: VoltTagTone.volt)
                  else if (isFull)
                    const VoltTag("FULL", tone: VoltTagTone.orange)
                  else
                    RichText(
                      text: TextSpan(
                        style: Volt.body(
                          size: 9.5,
                          color: Volt.muted,
                          weight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                        children: [
                          TextSpan(
                            text: '$slotsLeft ',
                            style: const TextStyle(color: Volt.ink),
                          ),
                          const TextSpan(text: 'LEFT'),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
