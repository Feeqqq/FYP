import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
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
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Header ----
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    Volt.pagePad, 14, Volt.pagePad, 0),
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
                              VoltEyebrow('STAFF · MATCH DAY'),
                              VoltGap(h: 6),
                              VoltTitle('GROUND CONTROL', size: 38),
                            ],
                          ),
                        ),
                        const VoltGap(w: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const VoltTag('LIVE', tone: VoltTagTone.live),
                            const VoltGap(w: 8),
                            VoltIconButton(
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
                    const VoltGap(h: 12),
                    Row(
                      children: [
                        VoltTag('STAFF ID: $staffId',
                            tone: VoltTagTone.neutral),
                        const VoltGap(w: 10),
                        Text(
                          'MATCH MANIFEST',
                          style: Volt.body(
                            size: 10,
                            color: Volt.muted,
                            weight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const VoltGap(h: 16),

              // ---- Filter chips ----
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: Volt.pagePad),
                child: Row(
                  children: [
                    _buildFilterPill("TODAY"),
                    const VoltGap(w: 8),
                    _buildFilterPill("TOMORROW"),
                    const VoltGap(w: 8),
                    _buildFilterPill("ALL SCHEDULED"),
                  ],
                ),
              ),

              const VoltGap(h: 16),

              // ---- Match list ----
              Expanded(
                child: StreamBuilder<List<Map<String, dynamic>>>(
                  stream: MatchRepository.watchAll(newestFirst: false),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(Volt.pagePad),
                          child: Text(
                            "ERROR: ${snapshot.error}",
                            textAlign: TextAlign.center,
                            style: Volt.body(
                              size: 13,
                              color: Volt.red,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      );
                    }
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Volt.volt),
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
                          Volt.pagePad, 2, Volt.pagePad, 24),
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
    return VoltChip(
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

    return VoltCard(
      watermark: watermark,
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
                      VoltNumber(dayLabel, size: 32, color: Volt.ink),
                      if (monthLabel.isNotEmpty) ...[
                        const VoltGap(w: 6),
                        VoltTitle(monthLabel, size: 22, color: Volt.volt),
                      ],
                    ],
                  ),
                  const VoltGap(h: 4),
                  Text(
                    time.toUpperCase(),
                    style: Volt.body(
                      size: 10,
                      color: Volt.muted,
                      weight: FontWeight.w800,
                      letterSpacing: 1.6,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  VoltTag(
                    isEnded ? 'ENDED' : 'LIVE',
                    tone: isEnded ? VoltTagTone.neutral : VoltTagTone.live,
                  ),
                  const VoltGap(h: 8),
                  Text(
                    "$joinedCount / $slots BOOKED",
                    style: Volt.body(
                      size: 10,
                      color: Volt.muted,
                      weight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const VoltGap(h: 14),

          VoltTitle(fieldName, size: 27),

          const VoltGap(h: 12),

          VoltProgress(slots == 0 ? 0 : joinedCount / slots),

          const VoltGap(h: 12),

          // Location & pinpoint panel
          VoltPanel(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    color: Volt.volt, size: 20),
                const VoltGap(w: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const VoltEyebrow('VENUE LOCATION', color: Volt.muted),
                      const VoltGap(h: 3),
                      Text(
                        displayLocation.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Volt.body(
                          size: 12.5,
                          color: Volt.ink,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (latitude != 0.0) ...[
                  const VoltGap(w: 8),
                  VoltIconButton(
                    Icons.pin_drop_outlined,
                    size: 38,
                    onTap: () =>
                        _openMapPinpoint(latitude, longitude, fieldName),
                  ),
                ],
              ],
            ),
          ),

          const VoltGap(h: 14),

          VoltButton(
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
        padding: const EdgeInsets.all(Volt.pagePad),
        child: VoltPanel(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.sports_soccer_outlined,
                  size: 48, color: Volt.muted),
              const VoltGap(h: 14),
              VoltTitle(
                _activeFilter == "ALL SCHEDULED"
                    ? "NO MATCHES PENDING."
                    : "SHIFT CLEAR.",
                size: 24,
                align: TextAlign.center,
              ),
              const VoltGap(h: 6),
              Text(
                _activeFilter == "TODAY"
                    ? "No matches scheduled for today."
                    : _activeFilter == "TOMORROW"
                        ? "No matches scheduled for tomorrow."
                        : "The manifest is completely empty.",
                textAlign: TextAlign.center,
                style: Volt.body(size: 12.5, color: Volt.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
