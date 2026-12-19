import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
import '../login_screen.dart';
import 'match_tracker_screen.dart';

class StaffDashboard extends StatefulWidget {
  final JomBolaUser user;

  const StaffDashboard({super.key, required this.user});

  @override
  State<StaffDashboard> createState() => _StaffDashboardState();
}

class _StaffDashboardState extends State<StaffDashboard> {
  static const List<String> _months = [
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

  static const List<String> _weekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  String _activeFilter = 'TODAY';
  late Stream<List<Map<String, dynamic>>> _matchesStream;

  @override
  void initState() {
    super.initState();
    _matchesStream = MatchRepository.watchAll(newestFirst: false);
  }

  void _retryLoad() {
    setState(() {
      _matchesStream = MatchRepository.watchAll(newestFirst: false);
    });
  }

  String _getDateString(int offsetDays) {
    DateTime target = DateTime.now().add(Duration(days: offsetDays));
    String day = target.day.toString().padLeft(2, '0');
    String month = target.month.toString().padLeft(2, '0');
    String year = target.year.toString().substring(2);
    return "$day/$month/$year";
  }

  String _formatHeaderDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    return '$weekday ${date.day} $month';
  }

  (String, String) _parseDateParts(String raw) {
    final parts = raw.split('/');
    if (parts.length >= 2) {
      final day = parts[0].trim();
      final monthNum = int.tryParse(parts[1].trim());
      if (monthNum != null && monthNum >= 1 && monthNum <= 12) {
        return (day, _months[monthNum - 1]);
      }
    }
    return (raw, '');
  }

  Future<void> _openMapPinpoint(double lat, double lng, String label) async {
    final Uri googleMapsUrl =
        Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lng");
    final Uri appleMapsUrl =
        Uri.parse("https://maps.apple.com/?q=$label&ll=$lat,$lng");

    try {
      if (await canLaunchUrl(googleMapsUrl)) {
        await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(appleMapsUrl)) {
        await launchUrl(appleMapsUrl, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch maps.';
      }
    } catch (e) {
      debugPrint("Map Launch Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    String todayString = _getDateString(0);
    String tomorrowString = _getDateString(1);
    String todayLabel = _formatHeaderDate(DateTime.now());
    String staffId = widget.user.email.split('@')[0];

    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Ui.pagePad, 12, Ui.pagePad, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UiEyebrow('Staff · $todayLabel'),
                              const UiGap(h: 2),
                              const UiTitle('Ground control', size: 24),
                            ],
                          ),
                        ),
                        const UiGap(w: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const UiTag('Live', tone: UiTagTone.live),
                            const UiGap(w: 8),
                            UiIconButton(
                              Icons.logout,
                              size: 32,
                              onTap: () async {
                                await AuthService.signOut();
                                if (context.mounted) {
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => LoginScreen()),
                                    (route) => false,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const UiGap(h: 4),
                    Text(
                      'Staff ID: $staffId',
                      style: Ui.body(size: 12, color: Ui.muted),
                    ),
                  ],
                ),
              ),

              const UiGap(h: 16),

              // ---- Filter chips ----
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                child: Row(
                  children: [
                    _buildFilterPill('TODAY', 'Today'),
                    const UiGap(w: 8),
                    _buildFilterPill('TOMORROW', 'Tomorrow'),
                    const UiGap(w: 8),
                    _buildFilterPill('ALL SCHEDULED', 'All scheduled'),
                  ],
                ),
              ),

              const UiGap(h: 16),

              // ---- Match list ----
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _matchesStream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(Ui.pagePad),
                        child: Column(
                          children: [
                            UiErrorBanner(
                              message: "Couldn't load matches",
                              detail: 'Check your connection and try again.',
                              onRetry: _retryLoad,
                            ),
                          ],
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildSkeletonList();
                    }

                    var allMatches = snapshot.data ?? [];

                    var filteredMatches = allMatches.where((doc) {
                      var data = doc;

                      bool isEnded = data['isEnded'] ?? false;
                      if (isEnded) return false;

                      String matchDate = data['date'] ?? "";

                      if (_activeFilter == "TODAY") {
                        return matchDate == todayString;
                      }
                      if (_activeFilter == "TOMORROW") {
                        return matchDate == tomorrowString;
                      }
                      return true;
                    }).toList();

                    if (filteredMatches.isEmpty) return _buildEmptyState();

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(
                          Ui.pagePad, 0, Ui.pagePad, 24),
                      itemCount: filteredMatches.length,
                      itemBuilder: (context, index) {
                        var match = filteredMatches[index];
                        String matchId = match['id'].toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildStaffMatchCard(
                              context, match, matchId),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterPill(String value, String label) {
    bool isActive = _activeFilter == value;
    return UiChip(
      label,
      selected: isActive,
      onTap: () => setState(() => _activeFilter = value),
    );
  }

  Widget _buildSkeletonList() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 0, Ui.pagePad, 24),
      itemCount: 3,
      separatorBuilder: (_, _) => const UiGap(h: 12),
      itemBuilder: (_, _) => const UiCard(
        padding: EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiSkeleton(width: 40, height: 36, radius: 8),
                UiGap(w: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiSkeleton(width: 150, height: 14),
                      UiGap(h: 8),
                      UiSkeleton(width: 180, height: 10),
                    ],
                  ),
                ),
                UiGap(w: 8),
                UiSkeleton(width: 48, height: 22, radius: 6),
              ],
            ),
            UiGap(h: 12),
            UiSkeleton(height: 4, radius: 99),
            UiGap(h: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                UiSkeleton(width: 140, height: 12),
                UiSkeleton(width: 68, height: 36, radius: 10),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffMatchCard(
      BuildContext context, Map<String, dynamic> match, String matchId) {
    int slots = match['totalSlots'] ?? 10;
    List joined = match['joinedPlayers'] ?? [];
    int joinedCount = joined.length;
    List checkedIn = match['checkedInEmails'] ?? [];
    bool isEnded = match['isEnded'] ?? false;
    bool isLive = !isEnded && checkedIn.isNotEmpty;

    String displayLocation = match['location'] ??
        match['city'] ??
        match['address'] ??
        'Location TBA';
    String time = match['time'] ?? 'TBA';
    String date = match['date'] ?? 'TBA';
    String fieldName = match['fieldName'] ?? 'Arena';
    String? format = match['format']?.toString().trim();

    double latitude = (match['latitude'] ?? 0.0).toDouble();
    double longitude = (match['longitude'] ?? 0.0).toDouble();

    final (dayLabel, monthLabel) = _parseDateParts(date);
    final metaLine = [
      time,
      if (format != null && format.isNotEmpty) format,
      '$joinedCount / $slots joined',
    ].join(' · ');

    void openGroundControl() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MatchTrackerScreen(
            matchId: matchId,
            matchTitle: fieldName,
          ),
        ),
      );
    }

    return UiCard(
      onTap: openGroundControl,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 42,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    UiNumber(dayLabel, size: 20, color: Ui.ink),
                    if (monthLabel.isNotEmpty) ...[
                      const UiGap(h: 2),
                      Text(
                        monthLabel,
                        style: Ui.body(
                          size: 11,
                          color: Ui.muted,
                          weight: FontWeight.w500,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const UiGap(w: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiTitle(fieldName, size: 17, maxLines: 1),
                    const UiGap(h: 2),
                    Text(
                      metaLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ui.body(size: 12, color: Ui.muted),
                    ),
                  ],
                ),
              ),
              const UiGap(w: 8),
              UiTag(
                isEnded
                    ? 'Ended'
                    : isLive
                        ? 'Live'
                        : 'Open',
                tone: isEnded
                    ? UiTagTone.neutral
                    : isLive
                        ? UiTagTone.live
                        : UiTagTone.neutral,
              ),
            ],
          ),

          const UiGap(h: 12),

          UiProgress(slots == 0 ? 0 : joinedCount / slots),

          const UiGap(h: 12),

          Row(
            children: [
              const Icon(Icons.location_on_outlined,
                  color: Ui.muted, size: 16),
              const UiGap(w: 6),
              Expanded(
                child: Text(
                  displayLocation,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.body(size: 12, color: Ui.muted),
                ),
              ),
              if (latitude != 0.0) ...[
                const UiGap(w: 8),
                UiIconButton(
                  Icons.pin_drop_outlined,
                  size: 32,
                  onTap: () =>
                      _openMapPinpoint(latitude, longitude, fieldName),
                ),
              ],
              const UiGap(w: 8),
              UiButton(
                'Open',
                variant: UiButtonVariant.ghost,
                height: 36,
                expand: false,
                onTap: openGroundControl,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    if (_activeFilter == 'TODAY') {
      return Padding(
        padding: const EdgeInsets.all(Ui.pagePad),
        child: UiEmptyState(
          title: 'No matches today',
          message:
              'Nothing scheduled for this day. Check all scheduled matches.',
          actionLabel: 'All scheduled',
          onAction: () => setState(() => _activeFilter = 'ALL SCHEDULED'),
        ),
      );
    }
    if (_activeFilter == 'TOMORROW') {
      return Padding(
        padding: const EdgeInsets.all(Ui.pagePad),
        child: UiEmptyState(
          title: 'No matches tomorrow',
          message:
              'Nothing scheduled for tomorrow. Check all scheduled matches.',
          actionLabel: 'All scheduled',
          onAction: () => setState(() => _activeFilter = 'ALL SCHEDULED'),
        ),
      );
    }
    return const Padding(
      padding: EdgeInsets.all(Ui.pagePad),
      child: UiEmptyState(
        title: 'No matches scheduled',
        message: 'Upcoming matches will appear here once published.',
      ),
    );
  }
}
