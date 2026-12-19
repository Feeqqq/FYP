import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../models/user_model.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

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
              style: Ui.body(
                size: 12.5,
                color: Ui.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Ui.green,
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
              style: Ui.body(
                size: 12.5,
                color: Ui.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: Ui.red,
          ),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    Ui.pagePad, 14, Ui.pagePad, 12),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 14),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiEyebrow('POST-MATCH'),
                        UiGap(h: 4),
                        UiTitle('RATE SQUAD', size: 34),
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
                        child: CircularProgressIndicator(color: Ui.volt),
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
                                Ui.pagePad, 8, Ui.pagePad, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const UiTitle("REPUTATION MATTERS.", size: 30),
                                const UiGap(h: 6),
                                Text(
                                  "Rate your teammates to build the JomBola community. Opponents are optional.",
                                  style: Ui.body(
                                      size: 12.5, color: Ui.muted),
                                ),
                                const UiGap(h: 24),

                                // --- TEAMMATES ---
                                const UiSectionHeader(
                                  "YOUR SQUAD",
                                  trailing: "REQUIRED",
                                ),
                                const UiGap(h: 12),
                                if (teammates.isEmpty)
                                  UiPanel(
                                    child: Text(
                                      "No teammates attended.",
                                      style: Ui.body(
                                          size: 12.5, color: Ui.muted),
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

                                const UiGap(h: 22),

                                // --- OPPONENTS ---
                                const UiSectionHeader(
                                  "OPPONENTS",
                                  trailing: "OPTIONAL",
                                ),
                                const UiGap(h: 12),
                                if (opponents.isEmpty)
                                  UiPanel(
                                    child: Text(
                                      "No opponents attended.",
                                      style: Ui.body(
                                          size: 12.5, color: Ui.muted),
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
                              Ui.pagePad, 12, Ui.pagePad, 16),
                          decoration: const BoxDecoration(
                            color: Ui.canvas,
                            border: Border(
                              top: BorderSide(color: Ui.hairline),
                            ),
                          ),
                          child: UiButton(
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
                                            style: Ui.body(
                                              size: 12.5,
                                              color: Ui.ink,
                                              weight: FontWeight.w800,
                                            ),
                                          ),
                                          backgroundColor: Ui.surface2,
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

    return UiCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UiAvatar(
                initial,
                size: 38,
                color: isTeammate ? Ui.volt : Ui.heatTint,
              ),
              const UiGap(w: 12),
              Expanded(child: UiTitle(name, size: 20)),
              UiTag(
                position,
                tone: isTeammate ? UiTagTone.volt : UiTagTone.neutral,
              ),
            ],
          ),
          const UiGap(h: 16),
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
                    color: active ? Ui.volt : Ui.muted,
                    size: 38,
                  ),
                ),
              );
            }),
          ),
          if (currentStars > 0) ...[
            const UiGap(h: 14),
            UiField(
              controller: _comments[email],
              hint: "Add a quick note (Optional)...",
            ),
          ],
        ],
      ),
    );
  }
}
