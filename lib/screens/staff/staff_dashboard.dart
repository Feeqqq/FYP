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

  String _activeFilter = "TODAY";

  String _getDateString(int offsetDays) {
    DateTime target = DateTime.now().add(Duration(days: offsetDays));
    String day = target.day.toString().padLeft(2, '0');
    String month = target.month.toString().padLeft(2, '0');
    String year = target.year.toString().substring(2);
    return "$day/$month/$year";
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
    return (raw.toUpperCase(), '');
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
    String staffId = widget.user.email.split('@')[0].toUpperCase();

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
                    Ui.pagePad, 14, Ui.pagePad, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UiEyebrow('STAFF · MATCH DAY'),
                              UiGap(h: 6),
                              UiTitle('GROUND CONTROL', size: 38),
                            ],
                          ),
                        ),
                        const UiGap(w: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const UiTag('LIVE', tone: UiTagTone.live),
                            const UiGap(w: 8),
                            UiIconButton(
                              Icons.logout,
                              size: 40,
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
                    const UiGap(h: 12),
                    Row(
                      children: [
                        UiTag('STAFF ID: $staffId',
                            tone: UiTagTone.neutral),
                        const UiGap(w: 10),
                        Text(
                          'MATCH MANIFEST',
                          style: Ui.body(
                            size: 10,
                            color: Ui.muted,
                            weight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ],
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
                    _buildFilterPill("TODAY"),
                    const UiGap(w: 8),
                    _buildFilterPill("TOMORROW"),
                    const UiGap(w: 8),
                    _buildFilterPill("ALL SCHEDULED"),
                  ],
                ),
              ),

              const UiGap(h: 16),

              // ---- Match list ----
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: MatchRepository.watchAll(newestFirst: false),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(Ui.pagePad),
                          child: Text(
                            "ERROR: ${snapshot.error}",
                            textAlign: TextAlign.center,
                            style: Ui.body(
                              size: 13,
                              color: Ui.red,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Ui.volt),
                      );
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
                          Ui.pagePad, 2, Ui.pagePad, 24),
                      itemCount: filteredMatches.length,
                      itemBuilder: (context, index) {
                        var match = filteredMatches[index];
                        String matchId = match['id'].toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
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

  Widget _buildFilterPill(String label) {
    bool isActive = _activeFilter == label;
    return UiChip(
      label,
      selected: isActive,
      onTap: () => setState(() => _activeFilter = label),
    );
  }

  Widget _buildStaffMatchCard(
      BuildContext context, Map<String, dynamic> match, String matchId) {
    int slots = match['totalSlots'] ?? 10;
    List joined = match['joinedPlayers'] ?? [];
    int joinedCount = joined.length;
    bool isEnded = match['isEnded'] ?? false;

    String displayLocation = match['location'] ??
        match['city'] ??
        match['address'] ??
        'LOCATION TBA';
    String time = match['time'] ?? 'TBA';
    String date = match['date'] ?? 'TBA';
    String fieldName = match['fieldName'] ?? 'ARENA';
    String? format = match['format']?.toString().trim();
    String? watermark =
        (format != null && format.isNotEmpty) ? format.toUpperCase() : null;

    double latitude = (match['latitude'] ?? 0.0).toDouble();
    double longitude = (match['longitude'] ?? 0.0).toDouble();

    final (dayLabel, monthLabel) = _parseDateParts(date);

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date block + status tag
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
                      UiNumber(dayLabel, size: 32, color: Ui.ink),
                      if (monthLabel.isNotEmpty) ...[
                        const UiGap(w: 6),
                        UiTitle(monthLabel, size: 22, color: Ui.volt),
                      ],
                    ],
                  ),
                  const UiGap(h: 4),
                  Text(
                    time.toUpperCase(),
                    style: Ui.body(
                      size: 10,
                      color: Ui.muted,
                      weight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  UiTag(
                    isEnded ? 'ENDED' : 'LIVE',
                    tone: isEnded ? UiTagTone.neutral : UiTagTone.live,
                  ),
                  const UiGap(h: 8),
                  Text(
                    "$joinedCount / $slots BOOKED",
                    style: Ui.body(
                      size: 10,
                      color: Ui.muted,
                      weight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const UiGap(h: 14),

          UiTitle(fieldName, size: 27),

          const UiGap(h: 12),

          UiProgress(slots == 0 ? 0 : joinedCount / slots),

          const UiGap(h: 12),

          // Location & pinpoint panel
          UiPanel(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: Ui.volt, size: 20),
                const UiGap(w: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const UiEyebrow('VENUE LOCATION', color: Ui.muted),
                      const UiGap(h: 3),
                      Text(
                        displayLocation.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Ui.body(
                          size: 12.5,
                          color: Ui.ink,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (latitude != 0.0) ...[
                  const UiGap(w: 8),
                  UiIconButton(
                    Icons.pin_drop_outlined,
                    size: 38,
                    onTap: () =>
                        _openMapPinpoint(latitude, longitude, fieldName),
                  ),
                ],
              ],
            ),
          ),

          const UiGap(h: 14),

          UiButton(
            'OPEN GROUND CONTROL',
            arrow: true,
            height: 46,
            onTap: openGroundControl,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Ui.pagePad),
        child: UiPanel(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sports_soccer_outlined,
                  size: 48, color: Ui.muted),
              const UiGap(h: 14),
              UiTitle(
                _activeFilter == "ALL SCHEDULED"
                    ? "NO MATCHES PENDING."
                    : "SHIFT CLEAR.",
                size: 24,
                align: TextAlign.center,
              ),
              const UiGap(h: 6),
              Text(
                _activeFilter == "TODAY"
                    ? "No matches scheduled for today."
                    : _activeFilter == "TOMORROW"
                        ? "No matches scheduled for tomorrow."
                        : "The manifest is completely empty.",
                textAlign: TextAlign.center,
                style: Ui.body(size: 12.5, color: Ui.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
