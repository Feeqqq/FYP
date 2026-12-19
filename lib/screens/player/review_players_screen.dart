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

  @override
  void initState() {
    super.initState();
    AuthService.getCurrentUser().then((u) {
      if (mounted) setState(() => _currentUser = u);
    });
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
                        UiTitle('SQUAD REVIEW', size: 34),
                      ],
                    ),
                  ],
                ),
              ),

              Expanded(
                child: StreamBuilder<Map<String, dynamic>?>(
                  stream: MatchRepository.watchMatch(widget.gameId),
                  builder: (context, matchSnap) {
                    final currentUser = _currentUser;
                    if (!matchSnap.hasData || currentUser == null) {
                      return const Center(
                        child: CircularProgressIndicator(color: Ui.volt),
                      );
                    }

                    var matchData = matchSnap.data ?? {};
                    List checkedInEmails = matchData['checkedInEmails'] ?? [];
                    List teammates = checkedInEmails
                        .where((email) => email != currentUser.email)
                        .toList();

                    if (teammates.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(Ui.pagePad),
                          child: UiPanel(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.person_off_outlined,
                                  size: 48,
                                  color: Ui.muted,
                                ),
                                const UiGap(h: 14),
                                const UiTitle(
                                  "NO TEAMMATES TO REVIEW.",
                                  size: 22,
                                  align: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                              Ui.pagePad, 8, Ui.pagePad, 16),
                          child: UiTitle(
                            "RATE YOUR SQUAD\nAT ${widget.fieldName.toUpperCase()}",
                            size: 26,
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                                Ui.pagePad, 0, Ui.pagePad, 24),
                            itemCount: teammates.length,
                            itemBuilder: (context, index) {
                              String targetEmail = teammates[index];

                              return FutureBuilder<JomBolaUser?>(
                                future:
                                    ProfileRepository.findByEmail(targetEmail),
                                builder: (context, userSnap) {
                                  if (!userSnap.hasData ||
                                      userSnap.data == null) {
                                    return const SizedBox.shrink();
                                  }

                                  var userData = userSnap.data!;
                                  String targetPlayerId = userData.uid;
                                  String displayName = (userData.displayName ??
                                          userData.email)
                                      .toString()
                                      .split('@')[0]
                                      .toUpperCase();
                                  String initial = displayName.isNotEmpty
                                      ? displayName[0]
                                      : 'P';

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Material(
                                      color: Ui.surface,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(Ui.rInner),
                                        side: const BorderSide(
                                            color: Ui.hairline),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () => _showCommentDialog(
                                          context,
                                          targetPlayerId,
                                          displayName,
                                          targetEmail,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(14),
                                          child: Row(
                                            children: [
                                              UiAvatar(
                                                initial,
                                                size: 40,
                                                color: Ui.squadBlueTint,
                                              ),
                                              const UiGap(w: 14),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    UiTitle(displayName,
                                                        size: 19),
                                                    const UiGap(h: 2),
                                                    const UiEyebrow(
                                                      "TAP TO RATE",
                                                      color: Ui.muted,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const Icon(
                                                Icons.rate_review_outlined,
                                                color: Ui.volt,
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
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
              title: UiTitle("RATE $playerName", size: 26),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const UiEyebrow(
                    "SPORTSMANSHIP RATING (REQUIRED)",
                    color: Ui.muted,
                  ),
                  const UiGap(h: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(5, (index) {
                      final active = index < selectedRating;
                      return GestureDetector(
                        onTap: () => setState(() => selectedRating = index + 1),
                        child: Icon(
                          active ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: active ? Ui.volt : Ui.muted,
                          size: 38,
                        ),
                      );
                    }),
                  ),
                  const UiGap(h: 20),
                  UiField(
                    controller: commentController,
                    hint: "LEAVE A COMMENT",
                    maxLines: 3,
                  ),
                  if (selectedRating == 0 && isSubmitting)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        "SELECT A STAR RATING.",
                        style: Ui.body(
                          size: 11.5,
                          color: Ui.red,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: UiButton(
                        "CANCEL",
                        variant: UiButtonVariant.ghost,
                        height: 44,
                        onTap: () => Navigator.pop(context),
                      ),
                    ),
                    const UiGap(w: 10),
                    Expanded(
                      child: UiButton(
                        "SUBMIT",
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
                                        "REVIEW SECURED.",
                                        style: Ui.body(
                                          size: 12.5,
                                          color: Ui.ink,
                                          weight: FontWeight.w800,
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
