import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../data/profile_repository.dart';
import '../../data/review_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class ReviewPlayersScreen extends StatefulWidget {
  final String gameId;
  final String fieldName;

  const ReviewPlayersScreen({
    super.key,
    required this.gameId,
    required this.fieldName,
  });

  @override
  _ReviewPlayersScreenState createState() => _ReviewPlayersScreenState();
}

class _ReviewPlayersScreenState extends State<ReviewPlayersScreen> {
  JomBolaUser? _currentUser;
  int _streamKey = 0;

  @override
  void initState() {
    super.initState();
    AuthService.getCurrentUser().then((u) {
      if (mounted) setState(() => _currentUser = u);
    });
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
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Ui.hairline)),
            ),
            child: const Row(
              children: [
                UiSkeleton(width: 32, height: 32, radius: 16),
                UiGap(w: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiSkeleton(width: 130, height: 12, radius: 4),
                      UiGap(h: 6),
                      UiSkeleton(width: 80, height: 10, radius: 4),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      ),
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
                      child: UiTitle('Squad review', size: 24),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: KeyedSubtree(
                  key: ValueKey(_streamKey),
                  child: StreamBuilder<Map<String, dynamic>?>(
                    stream: MatchRepository.watchMatch(widget.gameId),
                    builder: (context, matchSnap) {
                      if (matchSnap.hasError) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: Ui.pagePad),
                          child: Column(
                            children: [
                              UiErrorBanner(
                                message: "Couldn't load players",
                                detail: 'Check your connection and try again.',
                                onRetry: () => setState(() => _streamKey++),
                              ),
                            ],
                          ),
                        );
                      }

                      final currentUser = _currentUser;
                      if (!matchSnap.hasData || currentUser == null) {
                        return _buildSkeletonList();
                      }

                      var matchData = matchSnap.data ?? {};
                      List checkedInEmails = matchData['checkedInEmails'] ?? [];
                      List teammates = checkedInEmails
                          .where((email) => email != currentUser.email)
                          .toList();

                      if (teammates.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(
                              horizontal: Ui.pagePad, vertical: 8),
                          child: UiEmptyState(
                            title: "No teammates to review",
                            message:
                                "Other checked-in players from this match will appear here.",
                          ),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                                Ui.pagePad, 2, Ui.pagePad, 14),
                            child: Text(
                              "Rate your squad at ${widget.fieldName}",
                              style: Ui.body(size: 13, color: Ui.muted),
                            ),
                          ),
                          Expanded(
                            child: ListView.builder(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: Ui.pagePad),
                              itemCount: teammates.length,
                              itemBuilder: (context, index) {
                                String targetEmail = teammates[index];

                                return FutureBuilder<JomBolaUser?>(
                                  future: ProfileRepository.findByEmail(
                                      targetEmail),
                                  builder: (context, userSnap) {
                                    if (userSnap.connectionState ==
                                        ConnectionState.waiting) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        decoration: BoxDecoration(
                                          border: Border(
                                            top: index == 0
                                                ? const BorderSide(
                                                    color: Ui.hairline)
                                                : BorderSide.none,
                                            bottom: const BorderSide(
                                                color: Ui.hairline),
                                          ),
                                        ),
                                        child: const Row(
                                          children: [
                                            UiSkeleton(
                                                width: 32,
                                                height: 32,
                                                radius: 16),
                                            UiGap(w: 12),
                                            UiSkeleton(
                                                width: 120,
                                                height: 12,
                                                radius: 4),
                                          ],
                                        ),
                                      );
                                    }

                                    if (!userSnap.hasData ||
                                        userSnap.data == null) {
                                      return const SizedBox.shrink();
                                    }

                                    var userData = userSnap.data!;
                                    String targetPlayerId = userData.uid;
                                    String displayName = (userData.displayName ??
                                            userData.email)
                                        .toString()
                                        .split('@')[0];
                                    String initial = displayName.isNotEmpty
                                        ? displayName[0].toUpperCase()
                                        : 'P';

                                    return InkWell(
                                      onTap: () => _showCommentDialog(
                                        context,
                                        targetPlayerId,
                                        displayName,
                                        targetEmail,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 12),
                                        decoration: BoxDecoration(
                                          border: Border(
                                            top: index == 0
                                                ? const BorderSide(
                                                    color: Ui.hairline)
                                                : BorderSide.none,
                                            bottom: const BorderSide(
                                                color: Ui.hairline),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            UiAvatar(initial, size: 32),
                                            const UiGap(w: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    displayName,
                                                    style: Ui.body(
                                                      size: 14,
                                                      color: Ui.ink,
                                                      weight: FontWeight.w500,
                                                    ),
                                                  ),
                                                  const UiGap(h: 2),
                                                  Text(
                                                    "Tap to rate",
                                                    style: Ui.body(
                                                      size: 11,
                                                      color: Ui.muted,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const Icon(
                                              Icons.chevron_right,
                                              color: Ui.dim,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCommentDialog(
    BuildContext context,
    String targetUid,
    String playerName,
    String targetEmail,
  ) {
    TextEditingController commentController = TextEditingController();
    bool isSubmitting = false;
    int selectedRating = 0;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Ui.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Ui.rCard),
                side: const BorderSide(color: Ui.hairline),
              ),
              title: UiTitle("Rate $playerName", size: 18),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Sportsmanship rating (required)",
                    style: Ui.body(
                      size: 12,
                      color: Ui.muted,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const UiGap(h: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(5, (index) {
                      final active = index < selectedRating;
                      return GestureDetector(
                        onTap: () => setState(() => selectedRating = index + 1),
                        child: Icon(
                          active
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: active ? Ui.volt : Ui.hairlineStrong,
                          size: 34,
                        ),
                      );
                    }),
                  ),
                  const UiGap(h: 16),
                  Text(
                    "Comment (optional)",
                    style: Ui.body(
                      size: 12,
                      color: Ui.muted,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const UiGap(h: 6),
                  UiField(
                    controller: commentController,
                    hint: "Leave a comment",
                    maxLines: 3,
                  ),
                  if (selectedRating == 0 && isSubmitting)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        "Select a star rating.",
                        style: Ui.body(size: 12, color: Ui.red),
                      ),
                    ),
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: UiButton(
                        "Cancel",
                        variant: UiButtonVariant.ghost,
                        height: 44,
                        onTap: () => Navigator.pop(context),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiButton(
                        "Submit",
                        height: 44,
                        busy: isSubmitting && selectedRating > 0,
                        onTap: isSubmitting && selectedRating > 0
                            ? null
                            : () async {
                                if (selectedRating == 0) {
                                  setState(() => isSubmitting = true);
                                  return;
                                }

                                setState(() => isSubmitting = true);

                                await ReviewRepository.addPlayerReview({
                                  'reviewerId': _currentUser!.uid,
                                  'revieweeId': targetUid,
                                  'gameId': widget.gameId,
                                  'rating': selectedRating,
                                  'comment': commentController.text.trim(),
                                });

                                // THE TRIBUNAL TRIGGER
                                if (selectedRating <= 2) {
                                  await ReviewRepository.addPlayerReport({
                                    'status': 'pending',
                                    'rating': selectedRating,
                                    'reportedUserEmail': targetEmail,
                                    'reportedUserId': targetUid,
                                    'reason':
                                        commentController.text.trim().isEmpty
                                            ? "Poor sportsmanship rating received."
                                            : commentController.text.trim(),
                                    'matchFieldName': widget.fieldName,
                                  });
                                }

                                if (context.mounted) {
                                  Navigator.pop(context);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "Review submitted.",
                                        style: Ui.body(
                                          size: 13,
                                          color: Ui.ink,
                                          weight: FontWeight.w500,
                                        ),
                                      ),
                                      backgroundColor: Ui.green,
                                    ),
                                  );
                                }
                              },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
