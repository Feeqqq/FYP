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
  late Future<Map<String, dynamic>?> _matchFuture;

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

  void _reload() {
    setState(() {
      _matchFuture = MatchRepository.getMatch(widget.matchId);
    });
  }

  String _cap(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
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
              "Ratings submitted.",
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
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
              "Error submitting ratings: $e",
              style: Ui.body(size: 13, color: Ui.ink, weight: FontWeight.w500),
            ),
            backgroundColor: Ui.red,
          ),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  Widget _buildSkeleton() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 8, Ui.pagePad, 20),
      children: const [
        UiSkeleton(width: 200, height: 14, radius: 4),
        UiGap(h: 20),
        UiPanel(
          padding: EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UiSkeleton(width: 32, height: 32, radius: 16),
                  UiGap(w: 10),
                  UiSkeleton(width: 120, height: 12, radius: 4),
                ],
              ),
              UiGap(h: 14),
              UiSkeleton(height: 28, radius: 6),
            ],
          ),
        ),
        UiGap(h: 12),
        UiPanel(
          padding: EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UiSkeleton(width: 32, height: 32, radius: 16),
                  UiGap(w: 10),
                  UiSkeleton(width: 140, height: 12, radius: 4),
                ],
              ),
              UiGap(h: 14),
              UiSkeleton(height: 28, radius: 6),
            ],
          ),
        ),
      ],
    );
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
                padding:
                    const EdgeInsets.fromLTRB(Ui.pagePad, 10, Ui.pagePad, 12),
                child: Row(
                  children: [
                    UiIconButton(
                      Icons.arrow_back,
                      size: 32,
                      onTap: () => Navigator.pop(context),
                    ),
                    const UiGap(w: 10),
                    const Expanded(
                      child: UiTitle('Rate squad', size: 24),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: FutureBuilder<Map<String, dynamic>?>(
                  future: _matchFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return _buildSkeleton();
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding:
                            const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                        child: Column(
                          children: [
                            UiErrorBanner(
                              message: "Couldn't load match players",
                              detail: 'Check your connection and try again.',
                              onRetry: _reload,
                            ),
                          ],
                        ),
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

                    if (teammates.isEmpty && opponents.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: Ui.pagePad, vertical: 8),
                        child: UiEmptyState(
                          title: "No players to rate",
                          message:
                              "No other checked-in players were recorded for this match.",
                        ),
                      );
                    }

                    return Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(
                                Ui.pagePad, 2, Ui.pagePad, 20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Rate your teammates to build community trust. Opponents are optional.",
                                  style: Ui.body(size: 13, color: Ui.muted),
                                ),
                                const UiGap(h: 20),

                                // --- Teammates ---
                                const UiSectionHeader(
                                  "Your squad",
                                  trailing: "Required",
                                ),
                                const UiGap(h: 10),
                                if (teammates.isEmpty)
                                  UiPanel(
                                    child: Text(
                                      "No teammates attended.",
                                      style: Ui.body(size: 12, color: Ui.muted),
                                    ),
                                  )
                                else
                                  ...teammates.map(
                                    (p) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: _buildRatingCard(
                                        (p['name'] ?? 'Player').toString(),
                                        p['email'],
                                        _cap((p['position'] ?? 'Any')
                                            .toString()),
                                        true,
                                      ),
                                    ),
                                  ),

                                const UiGap(h: 20),

                                // --- Opponents ---
                                const UiSectionHeader(
                                  "Opponents",
                                  trailing: "Optional",
                                ),
                                const UiGap(h: 10),
                                if (opponents.isEmpty)
                                  UiPanel(
                                    child: Text(
                                      "No opponents attended.",
                                      style: Ui.body(size: 12, color: Ui.muted),
                                    ),
                                  )
                                else
                                  ...opponents.map(
                                    (p) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: _buildRatingCard(
                                        (p['name'] ?? 'Player').toString(),
                                        p['email'],
                                        _cap((p['position'] ?? 'Any')
                                            .toString()),
                                        false,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),

                        // --- Sticky Submit ---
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
                            "Submit rating",
                            height: 48,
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
                                            "Rate all teammates to continue.",
                                            style: Ui.body(
                                              size: 13,
                                              color: Ui.ink,
                                              weight: FontWeight.w500,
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
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UiAvatar(initial, size: 32),
              const UiGap(w: 10),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ui.body(
                    size: 14,
                    color: Ui.ink,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
              UiTag(
                position,
                tone: isTeammate ? UiTagTone.blue : UiTagTone.neutral,
              ),
            ],
          ),
          const UiGap(h: 12),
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
                    color: active ? Ui.volt : Ui.hairlineStrong,
                    size: 34,
                  ),
                ),
              );
            }),
          ),
          if (currentStars > 0) ...[
            const UiGap(h: 12),
            UiField(
              controller: _comments[email],
              hint: "Add a quick note (optional)",
            ),
          ],
        ],
      ),
    );
  }
}
