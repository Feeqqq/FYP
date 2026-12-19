import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

class PostMatchRatingScreen extends StatefulWidget {
  final String matchId;
  final JomBolaUser currentUser;
  final List joinedPlayers;
  final String currentUserTeam;

  const PostMatchRatingScreen({
    super.key,
    required this.matchId,
    required this.currentUser,
    required this.joinedPlayers,
    required this.currentUserTeam,
  });

  @override
  _PostMatchRatingScreenState createState() => _PostMatchRatingScreenState();
}

class _PostMatchRatingScreenState extends State<PostMatchRatingScreen> {
  final Map<String, int> _ratings = {};
  final Map<String, TextEditingController> _comments = {};
  bool _isSubmitting = false;
  late final Future<Map<String, dynamic>?> _matchFuture;

  @override
  void initState() {
    super.initState();
    _matchFuture = MatchRepository.getMatch(widget.matchId);
    for (var player in widget.joinedPlayers) {
      if (player is Map && player['email'] != widget.currentUser.email) {
        _comments[player['email']] = TextEditingController();
      }
    }
  }

  @override
  void dispose() {
    for (var controller in _comments.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submitRatings() async {
    setState(() => _isSubmitting = true);

    try {
      await MatchRepository.submitRatings(
        matchId: widget.matchId,
        reviewerEmail: widget.currentUser.email,
        ratings: _ratings,
        comments: {
          for (final entry in _comments.entries)
            if (entry.value.text.trim().isNotEmpty)
              entry.key: entry.value.text.trim(),
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "REPUTATION SCORES LOCKED IN.",
              style: Volt.body(
                size: 12.5,
                color: Volt.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Volt.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "SYSTEM ERROR: $e",
              style: Volt.body(
                size: 12.5,
                color: Volt.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Volt.red,
          ),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    Volt.pagePad, 14, Volt.pagePad, 12),
                child: Row(
                  children: [
                    VoltIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const VoltGap(w: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VoltEyebrow('POST-MATCH'),
                        VoltGap(h: 4),
                        VoltTitle('RATE SQUAD', size: 34),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: FutureBuilder<Map<String, dynamic>?>(
                  future: _matchFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: Volt.volt),
                      );
                    }

                    var matchData = snapshot.data ?? {};
                    List checkedInEmails = matchData['checkedInEmails'] ?? [];

                    List actualAttendees = widget.joinedPlayers.where((p) {
                      if (p is Map) return checkedInEmails.contains(p['email']);
                      return false;
                    }).toList();

                    List teammates = actualAttendees
                        .where((p) =>
                            p['team'] == widget.currentUserTeam &&
                            p['email'] != widget.currentUser.email)
                        .toList();
                    List opponents = actualAttendees
                        .where((p) =>
                            p['team'] != widget.currentUserTeam &&
                            p['email'] != widget.currentUser.email)
                        .toList();

                    return Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(
                                Volt.pagePad, 8, Volt.pagePad, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const VoltTitle("REPUTATION MATTERS.", size: 30),
                                const VoltGap(h: 6),
                                Text(
                                  "Rate your teammates to build the JomBola community. Opponents are optional.",
                                  style: Volt.body(
                                      size: 12.5, color: Volt.muted),
                                ),
                                const VoltGap(h: 24),

                                // --- TEAMMATES ---
                                const VoltSectionHeader(
                                  "YOUR SQUAD",
                                  trailing: "REQUIRED",
                                ),
                                const VoltGap(h: 12),
                                if (teammates.isEmpty)
                                  VoltPanel(
                                    child: Text(
                                      "No teammates attended.",
                                      style: Volt.body(
                                          size: 12.5, color: Volt.muted),
                                    ),
                                  )
                                else
                                  ...teammates.map(
                                    (p) => Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: _buildRatingCard(
                                        (p['name'] ?? 'PLAYER').toString(),
                                        p['email'],
                                        (p['position'] ?? 'ANY').toString(),
                                        true,
                                      ),
                                    ),
                                  ),

                                const VoltGap(h: 22),

                                // --- OPPONENTS ---
                                const VoltSectionHeader(
                                  "OPPONENTS",
                                  trailing: "OPTIONAL",
                                ),
                                const VoltGap(h: 12),
                                if (opponents.isEmpty)
                                  VoltPanel(
                                    child: Text(
                                      "No opponents attended.",
                                      style: Volt.body(
                                          size: 12.5, color: Volt.muted),
                                    ),
                                  )
                                else
                                  ...opponents.map(
                                    (p) => Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: _buildRatingCard(
                                        (p['name'] ?? 'PLAYER').toString(),
                                        p['email'],
                                        (p['position'] ?? 'ANY').toString(),
                                        false,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        // --- STICKY SUBMIT ---
                        Container(
                          padding: const EdgeInsets.fromLTRB(
                              Volt.pagePad, 12, Volt.pagePad, 16),
                          decoration: const BoxDecoration(
                            color: Volt.canvas,
                            border: Border(
                              top: BorderSide(color: Volt.hairline),
                            ),
                          ),
                          child: VoltButton(
                            "SUBMIT RATING",
                            arrow: true,
                            height: 58,
                            busy: _isSubmitting,
                            onTap: _isSubmitting
                                ? null
                                : () {
                                    final allTeammatesRated = teammates.every(
                                        (p) =>
                                            _ratings.containsKey(p['email']));
                                    if (!allTeammatesRated) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            "RATE ALL TEAMMATES TO CONTINUE.",
                                            style: Volt.body(
                                              size: 12.5,
                                              color: Volt.ink,
                                              weight: FontWeight.w800,
                                            ),
                                          ),
                                          backgroundColor: Volt.surface2,
                                        ),
                                      );
                                      return;
                                    }
                                    _submitRatings();
                                  },
                          ),
                        ),
                      ],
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

  Widget _buildRatingCard(
    String name,
    String email,
    String position,
    bool isTeammate,
  ) {
    int currentStars = _ratings[email] ?? 0;
    String initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'P';

    return VoltCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VoltAvatar(
                initial,
                size: 38,
                color: isTeammate ? Volt.volt : Volt.heatTint,
              ),
              const VoltGap(w: 12),
              Expanded(child: VoltTitle(name, size: 20)),
              VoltTag(
                position,
                tone: isTeammate ? VoltTagTone.volt : VoltTagTone.neutral,
              ),
            ],
          ),
          const VoltGap(h: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(5, (index) {
              int starValue = index + 1;
              final active = starValue <= currentStars;
              return GestureDetector(
                onTap: () => setState(() => _ratings[email] = starValue),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    active ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: active ? Volt.volt : Volt.muted,
                    size: 38,
                  ),
                ),
              );
            }),
          ),
          if (currentStars > 0) ...[
            const VoltGap(h: 14),
            VoltField(
              controller: _comments[email],
              hint: "Add a quick note (Optional)...",
            ),
          ],
        ],
      ),
    );
  }
}
