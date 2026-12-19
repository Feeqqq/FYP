import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../data/match_repository.dart';
import '../../data/notification_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
import '../boarding_pass_screen.dart';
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
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  String _dateFilter = "ALL DATES";
  String _formatFilter = "ALL SQUADS";
  int _distanceFilter = 9999;
  bool _onlyOpenSlots = false;
  int _streamKey = 0;

  LatLng? _searchCenter;
  String _locationLabel = "Locating...";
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
        _useFallbackLocation("GPS off");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 5));
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 8));
        if (permission == LocationPermission.denied) {
          _useFallbackLocation("Location denied");
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _useFallbackLocation("Location blocked");
        return;
      }

      // Never let a slow/hung GPS (common on web) freeze the feed forever.
      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(const Duration(seconds: 8));
      if (mounted) {
        setState(() {
          _searchCenter = LatLng(position.latitude, position.longitude);
          _locationLabel = "Near GPS";
          _isLoadingLocation = false;
        });
      }
    } catch (_) {
      _useFallbackLocation("Location unavailable");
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
        _locationLabel = "Custom pin";
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Search location updated.",
            style: Ui.body(
              size: 13,
              color: Ui.onVolt,
              weight: FontWeight.w600,
            ),
          ),
          backgroundColor: Ui.volt,
        ),
      );
    }
  }

  void _resetToLiveLocation() {
    setState(() {
      _isLoadingLocation = true;
      _locationLabel = "Locating...";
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
    if (name != null && name.isNotEmpty) return name;
    return widget.user.email.split('@')[0];
  }

  String _playerInitial() {
    final name = _playerName();
    return name.isNotEmpty ? name[0].toUpperCase() : 'P';
  }

  String _dateChipLabel() {
    switch (_dateFilter) {
      case 'TODAY':
        return 'Today';
      case 'TOMORROW':
        return 'Tomorrow';
      case 'THIS WEEK':
        return 'This week';
      default:
        return 'All dates';
    }
  }

  String _emptyTitle() {
    switch (_dateFilter) {
      case 'TODAY':
        return 'No matches today';
      case 'TOMORROW':
        return 'No matches tomorrow';
      case 'THIS WEEK':
        return 'No matches this week';
      default:
        return 'No matches found';
    }
  }

  Widget _buildUiDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Ui.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(Ui.rCard)),
        side: BorderSide(color: Ui.hairline),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(Ui.pagePad),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              UiPanel(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiAvatar(_playerInitial(), size: 40),
                    const UiGap(h: 12),
                    UiEyebrow(
                      widget.user.role == 'field_owner'
                          ? 'Field owner'
                          : 'Player',
                    ),
                    const UiGap(h: 4),
                    UiTitle(_playerName(), size: 19),
                    const UiGap(h: 2),
                    Text(
                      widget.user.email,
                      style: Ui.body(size: 12, color: Ui.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const UiGap(h: 16),
              _buildDrawerItem(
                icon: Icons.person_outline,
                title: "Profile",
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
                title: "Stats",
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
                title: "My bookings",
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
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(color: Ui.hairline, height: 1),
              ),
              if (widget.user.role == 'field_owner')
                _buildDrawerItem(
                  icon: Icons.business_center_outlined,
                  title: "Switch to owner dashboard",
                  accent: Ui.heatTint,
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
                  title: "Partner with us",
                  accent: Ui.volt,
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
              UiButton(
                "Log out",
                variant: UiButtonVariant.ghost,
                height: 48,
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
    final color = accent ?? Ui.ink;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Ui.rInner),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            children: [
              Icon(icon, color: color, size: 19),
              const UiGap(w: 12),
              Expanded(
                child: Text(
                  title,
                  style: Ui.body(
                    size: 14,
                    color: color,
                    weight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: Ui.dim, size: 18),
            ],
          ),
        ),
      ),
    );
  }

  void _openFilterSheet(String filterType) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Ui.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Ui.rCard)),
      ),
      builder: (BuildContext sheetContext) {
        final title = filterType == 'DISTANCE'
            ? 'Distance'
            : filterType == 'DATE'
                ? 'Date'
                : 'Format';

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UiEyebrow('Filter matches'),
                const UiGap(h: 4),
                UiTitle(title, size: 19),
                const UiGap(h: 14),
                if (filterType == 'DISTANCE') ...[
                  _buildSheetOption(
                      sheetContext,
                      "Any distance",
                      () => setState(() => _distanceFilter = 9999),
                      _distanceFilter == 9999),
                  _buildSheetOption(
                      sheetContext,
                      "Within 10 km",
                      () => _handleDistanceSelection(sheetContext, 10),
                      _distanceFilter == 10,
                      autoClose: false),
                  _buildSheetOption(
                      sheetContext,
                      "Within 25 km",
                      () => _handleDistanceSelection(sheetContext, 25),
                      _distanceFilter == 25,
                      autoClose: false),
                  _buildSheetOption(
                      sheetContext,
                      "Within 50 km",
                      () => _handleDistanceSelection(sheetContext, 50),
                      _distanceFilter == 50,
                      autoClose: false),
                ] else if (filterType == 'DATE') ...[
                  _buildSheetOption(
                      sheetContext,
                      "All dates",
                      () => setState(() => _dateFilter = "ALL DATES"),
                      _dateFilter == "ALL DATES"),
                  _buildSheetOption(
                      sheetContext,
                      "Today",
                      () => setState(() => _dateFilter = "TODAY"),
                      _dateFilter == "TODAY"),
                  _buildSheetOption(
                      sheetContext,
                      "Tomorrow",
                      () => setState(() => _dateFilter = "TOMORROW"),
                      _dateFilter == "TOMORROW"),
                  _buildSheetOption(
                      sheetContext,
                      "This week",
                      () => setState(() => _dateFilter = "THIS WEEK"),
                      _dateFilter == "THIS WEEK"),
                ] else if (filterType == 'FORMAT') ...[
                  _buildSheetOption(
                      sheetContext,
                      "All formats",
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
            "Location unavailable. Enable GPS or drop a pin.",
            style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
          ),
          backgroundColor: Ui.red,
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
    bool isActive, {
    bool autoClose = true,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isActive ? Ui.surface2 : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Ui.rInner),
          side: BorderSide(color: isActive ? Ui.hairlineStrong : Ui.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            onTap();
            if (autoClose) {
              Navigator.pop(sheetContext);
            }
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: Ui.body(
                    size: 14,
                    weight: isActive ? FontWeight.w600 : FontWeight.w500,
                    color: isActive ? Ui.ink : Ui.muted,
                  ),
                ),
                if (isActive)
                  const Icon(Icons.check_circle, color: Ui.ink, size: 18)
                else
                  const Icon(Icons.circle_outlined, color: Ui.dim, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonList() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Ui.hairline)),
      ),
      child: Column(
        children: List.generate(3, (index) {
          return Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              border: index == 2
                  ? null
                  : const Border(bottom: BorderSide(color: Ui.hairline)),
            ),
            child: const Row(
              children: [
                UiSkeleton(width: 36, height: 36, radius: 6),
                UiGap(w: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiSkeleton(width: 160, height: 10, radius: 4),
                      UiGap(h: 7),
                      UiSkeleton(width: 110, height: 10, radius: 4),
                    ],
                  ),
                ),
                UiGap(w: 12),
                UiSkeleton(width: 40, height: 10, radius: 4),
              ],
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCustomLoc = _locationLabel.contains("Custom");

    return Scaffold(
      backgroundColor: Ui.canvas,
      drawer: _buildUiDrawer(context),
      body: UiBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Header ----
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(Ui.pagePad, 12, Ui.pagePad, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: _overrideSearchLocation,
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: UiEyebrow(
                                    'Kuala Lumpur · $_locationLabel',
                                    color: isCustomLoc ? Ui.heatTint : Ui.muted,
                                  ),
                                ),
                                if (isCustomLoc) ...[
                                  const UiGap(w: 6),
                                  GestureDetector(
                                    onTap: _resetToLiveLocation,
                                    child: const Icon(
                                      Icons.my_location,
                                      size: 13,
                                      color: Ui.muted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const UiGap(h: 2),
                            const UiTitle('Near you', size: 24),
                          ],
                        ),
                      ),
                    ),
                    const UiGap(w: 8),
                    Row(
                      children: [
                        StreamBuilder<List<Map<String, dynamic>>>(
                          stream: NotificationRepository.watchUnread(
                              widget.user.uid),
                          builder: (context, snapshot) {
                            final unreadCount =
                                snapshot.hasData ? snapshot.data!.length : 0;
                            final badge = unreadCount > 0
                                ? (unreadCount > 9 ? '9+' : '$unreadCount')
                                : null;
                            return UiIconButton(
                              Icons.notifications_none,
                              size: 32,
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
                        const UiGap(w: 8),
                        Builder(
                          builder: (drawerCtx) => GestureDetector(
                            onTap: () => Scaffold.of(drawerCtx).openDrawer(),
                            child: UiAvatar(_playerInitial(), size: 32),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ---- Filter Chips ----
              const UiGap(h: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                child: Row(
                  children: [
                    UiChip(
                      _dateChipLabel(),
                      selected: _dateFilter == "ALL DATES",
                      onTap: () => _openFilterSheet('DATE'),
                    ),
                    const UiGap(w: 8),
                    UiChip(
                      "5v5",
                      selected: _formatFilter == "5v5",
                      onTap: () => setState(() {
                        _formatFilter =
                            _formatFilter == "5v5" ? "ALL SQUADS" : "5v5";
                      }),
                    ),
                    const UiGap(w: 8),
                    UiChip(
                      "9v9",
                      selected: _formatFilter == "9v9",
                      onTap: () => setState(() {
                        _formatFilter =
                            _formatFilter == "9v9" ? "ALL SQUADS" : "9v9";
                      }),
                    ),
                    const UiGap(w: 8),
                    UiChip(
                      "Open slots",
                      selected: _onlyOpenSlots,
                      onTap: () =>
                          setState(() => _onlyOpenSlots = !_onlyOpenSlots),
                    ),
                    const UiGap(w: 8),
                    UiChip(
                      _distanceFilter == 9999
                          ? "Distance"
                          : "< $_distanceFilter km",
                      selected: _distanceFilter != 9999,
                      onTap: () => _openFilterSheet('DISTANCE'),
                    ),
                  ],
                ),
              ),

              const UiGap(h: 16),

              // ---- Match Feed ----
              Expanded(
                child: _isLoadingLocation
                    ? _buildSkeletonList()
                    : KeyedSubtree(
                        key: ValueKey(_streamKey),
                        child: StreamBuilder<List<Map<String, dynamic>>>(
                          stream: MatchRepository.watchAll(newestFirst: false),
                          builder: (context, snapshot) {
                            if (snapshot.hasError) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: Ui.pagePad),
                                child: Column(
                                  children: [
                                    UiErrorBanner(
                                      message: "Couldn't load matches",
                                      detail:
                                          'Check your connection and try again.',
                                      onRetry: () =>
                                          setState(() => _streamKey++),
                                    ),
                                  ],
                                ),
                              );
                            }
                            if (snapshot.connectionState ==
                                ConnectionState.waiting) {
                              return _buildSkeletonList();
                            }

                            var allMatches = snapshot.data ?? [];

                            var filteredMatches = allMatches.where((data) {
                              String matchDate = data['date'] ?? "";
                              String matchTime = data['time'] ?? "";
                              String matchFormat = data['matchFormat'] ?? "";

                              bool isEnded = data['isEnded'] ?? false;
                              if (isEnded ||
                                  _isPastMatch(matchDate, matchTime)) {
                                return false;
                              }

                              if (_onlyOpenSlots) {
                                final joined = data['joinedPlayers'] ?? [];
                                final slots = data['totalSlots'] ?? 10;
                                if (joined.length >= slots) return false;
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
                                if (distanceInKm > _distanceFilter) {
                                  return false;
                                }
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
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: Ui.pagePad, vertical: 8),
                                child: UiEmptyState(
                                  title: _emptyTitle(),
                                  message:
                                      'Nothing open near you for this filter. Try another date.',
                                  actionLabel: 'Show all dates',
                                  onAction: () => setState(() {
                                    _dateFilter = 'ALL DATES';
                                    _formatFilter = 'ALL SQUADS';
                                    _distanceFilter = 9999;
                                    _onlyOpenSlots = false;
                                  }),
                                ),
                              );
                            }

                            final restMatches = filteredMatches.sublist(1);

                            return ListView(
                              padding: const EdgeInsets.fromLTRB(
                                  Ui.pagePad, 0, Ui.pagePad, 16),
                              children: [
                                _buildFeaturedMatchCard(
                                  context,
                                  filteredMatches.first,
                                  filteredMatches.first['id'].toString(),
                                  _computeDistance(filteredMatches.first),
                                ),
                                if (restMatches.isNotEmpty) ...[
                                  const UiGap(h: 20),
                                  const UiEyebrow('Later this week'),
                                  const UiGap(h: 10),
                                  Container(
                                    decoration: const BoxDecoration(
                                      border: Border(
                                        top: BorderSide(color: Ui.hairline),
                                      ),
                                    ),
                                    child: Column(
                                      children: restMatches.map((match) {
                                        return _buildMatchRow(
                                          context,
                                          match,
                                          match['id'].toString(),
                                          _computeDistance(match),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
              ),

              // ---- Bottom Dock ----
              UiDock(
                currentIndex: 0,
                items: [
                  const UiDockItem(Icons.bolt, 'Feed'),
                  UiDockItem(
                    Icons.calendar_today_outlined,
                    'Bookings',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MyBookingsScreen(user: widget.user),
                      ),
                    ),
                  ),
                  UiDockItem(
                    Icons.bar_chart_rounded,
                    'Stats',
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StatsScreen(user: widget.user),
                      ),
                    ),
                  ),
                  UiDockItem(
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
            ],
          ),
        ),
      ),
    );
  }

  String _computeDistance(Map<String, dynamic> match) {
    if (_searchCenter == null ||
        match['latitude'] == null ||
        match['longitude'] == null) {
      return '';
    }
    final double mLat = (match['latitude'] ?? 0.0).toDouble();
    final double mLng = (match['longitude'] ?? 0.0).toDouble();
    if (mLat == 0.0 || mLng == 0.0) return '';
    final double dist = Geolocator.distanceBetween(
          _searchCenter!.latitude,
          _searchCenter!.longitude,
          mLat,
          mLng,
        ) /
        1000;
    return '${dist.toStringAsFixed(1)} km';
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
      (p) => p is Map
          ? p['email'] == widget.user.email
          : p == widget.user.email,
    );

    String fieldName = (match['fieldName'] ?? 'Arena').toString();
    String displayLocation = (match['location'] ??
            match['city'] ??
            match['address'] ??
            'Location TBA')
        .toString();
    String kickoffTime = (match['time'] ?? 'TBA').toString();
    String matchFormat = (match['matchFormat'] ?? '5v5').toString();
    String price = _formatPrice(match['pricePerPlayer']);

    final parsedDate = _parseMatchDate((match['date'] ?? '').toString());
    final dayStr = parsedDate != null
        ? parsedDate.day.toString()
        : (match['date'] ?? 'TBA').toString();
    final monthStr = parsedDate != null ? _months[parsedDate.month - 1] : '';
    final weekdayStr =
        parsedDate != null ? _weekdays[parsedDate.weekday - 1] : '';

    final eyebrowParts = <String>[
      'Next up',
      if (parsedDate != null) '$weekdayStr $dayStr $monthStr',
      kickoffTime,
    ];

    final metaParts = <String>[
      matchFormat,
      displayLocation,
      'RM$price a player',
      if (distanceText.isNotEmpty) distanceText,
    ];

    final previewPlayers = joined.take(3).toList();
    final ratio = slots > 0 ? (joinedCount / slots).clamp(0.0, 1.0) : 0.0;

    void openDetails() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GameDetailsScreen(matchId: id, user: widget.user),
        ),
      );
    }

    void openTicket() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => BoardingPassScreen(
            matchId: id,
            matchData: match,
            user: widget.user,
          ),
        ),
      );
    }

    return UiCard(
      onTap: openDetails,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: UiEyebrow(eyebrowParts.join(' · ')),
              ),
              const UiGap(w: 8),
              if (alreadyJoined)
                const UiTag("You're in", tone: UiTagTone.volt)
              else if (isFull)
                const UiTag('Full', tone: UiTagTone.red)
              else
                const UiTag('Open', tone: UiTagTone.volt),
            ],
          ),
          const UiGap(h: 8),
          UiTitle(fieldName, size: 19),
          const UiGap(h: 2),
          Text(
            metaParts.join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Ui.body(size: 12, color: Ui.muted),
          ),
          const UiGap(h: 12),
          if (isFull)
            ClipRRect(
              borderRadius: BorderRadius.circular(Ui.rPill),
              child: const SizedBox(
                height: 4,
                width: double.infinity,
                child: ColoredBox(color: Ui.red),
              ),
            )
          else
            UiProgress(ratio, accent: true),
          const UiGap(h: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    if (previewPlayers.isNotEmpty) ...[
                      SizedBox(
                        height: 28,
                        width: (previewPlayers.length - 1) * 21.0 + 28.0,
                        child: Stack(
                          children: [
                            for (int i = 0; i < previewPlayers.length; i++)
                              Positioned(
                                left: i * 21.0,
                                child: UiAvatar(
                                  _playerAvatarInitial(previewPlayers[i]),
                                  size: 28,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const UiGap(w: 8),
                    ],
                    Expanded(
                      child: RichText(
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        text: TextSpan(
                          style: Ui.body(size: 12, color: Ui.muted),
                          children: [
                            TextSpan(
                              text: '$joinedCount',
                              style: const TextStyle(
                                color: Ui.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const TextSpan(text: ' joined · '),
                            TextSpan(
                              text: '$slotsLeft',
                              style: const TextStyle(
                                color: Ui.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const TextSpan(text: ' slots left'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const UiGap(w: 10),
              if (alreadyJoined)
                TextButton(
                  onPressed: openTicket,
                  style: TextButton.styleFrom(
                    foregroundColor: Ui.muted,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 36),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('View ticket'),
                )
              else if (isFull)
                const UiButton(
                  'Match full',
                  variant: UiButtonVariant.dark,
                  height: 40,
                  expand: false,
                  onTap: null,
                )
              else
                UiButton(
                  'Join match',
                  height: 40,
                  expand: false,
                  onTap: openDetails,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMatchRow(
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
      (p) => p is Map
          ? p['email'] == widget.user.email
          : p == widget.user.email,
    );

    String fieldName = (match['fieldName'] ?? 'Arena').toString();
    String kickoffTime = (match['time'] ?? 'TBA').toString();
    String matchFormat = (match['matchFormat'] ?? '5v5').toString();
    String price = _formatPrice(match['pricePerPlayer']);

    final parsedDate = _parseMatchDate((match['date'] ?? '').toString());
    final dayStr = parsedDate != null
        ? parsedDate.day.toString().padLeft(2, '0')
        : '--';
    final monthStr = parsedDate != null ? _months[parsedDate.month - 1] : '';
    final weekdayStr =
        parsedDate != null ? _weekdays[parsedDate.weekday - 1] : '';

    final metaParts = <String>[
      if (weekdayStr.isNotEmpty) '$weekdayStr $kickoffTime' else kickoffTime,
      matchFormat,
      '$joinedCount joined',
      if (distanceText.isNotEmpty) distanceText,
    ];

    return InkWell(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => GameDetailsScreen(matchId: id, user: widget.user),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Ui.hairline)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 42,
              child: Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Column(
                  children: [
                    UiNumber(dayStr, size: 20, color: Ui.ink),
                    const UiGap(h: 3),
                    Text(
                      monthStr.isNotEmpty ? monthStr : 'TBA',
                      style: Ui.body(
                        size: 11,
                        color: Ui.muted,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const UiGap(w: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fieldName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ui.body(
                      size: 14,
                      color: Ui.ink,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const UiGap(h: 2),
                  Text(
                    metaParts.join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Ui.body(size: 12, color: Ui.muted),
                  ),
                ],
              ),
            ),
            const UiGap(w: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                UiNumber('RM$price', size: 15, color: Ui.ink),
                const UiGap(h: 2),
                if (alreadyJoined)
                  Text(
                    "In",
                    style: Ui.body(
                      size: 11,
                      color: Ui.green,
                      weight: FontWeight.w600,
                    ),
                  )
                else if (isFull)
                  Text(
                    "Full",
                    style: Ui.body(
                      size: 11,
                      color: Ui.red,
                      weight: FontWeight.w500,
                    ),
                  )
                else
                  Text(
                    '$slotsLeft left',
                    style: Ui.body(size: 11, color: Ui.muted),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
