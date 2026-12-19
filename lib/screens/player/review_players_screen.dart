import 'package:flutter/material.dart';

import '../../data/match_repository.dart';
import '../../data/profile_repository.dart';
import '../../data/review_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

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
                        VoltTitle('SQUAD REVIEW', size: 34),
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
                        child: CircularProgressIndicator(color: Volt.volt),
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
                          padding: const EdgeInsets.all(Volt.pagePad),
                          child: VoltPanel(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.person_off_outlined,
                                  size: 48,
                                  color: Volt.muted,
                                ),
                                const VoltGap(h: 14),
                                const VoltTitle(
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
                              Volt.pagePad, 8, Volt.pagePad, 16),
                          child: VoltTitle(
                            "RATE YOUR SQUAD\nAT ${widget.fieldName.toUpperCase()}",
                            size: 26,
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(
                                Volt.pagePad, 0, Volt.pagePad, 24),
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
                                      color: Volt.surface,
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(Volt.rInner),
                                        side: const BorderSide(
                                            color: Volt.hairline),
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
                                              VoltAvatar(
                                                initial,
                                                size: 40,
                                                color: Volt.squadBlueTint,
                                              ),
                                              const VoltGap(w: 14),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    VoltTitle(displayName,
                                                        size: 19),
                                                    const VoltGap(h: 2),
                                                    const VoltEyebrow(
                                                      "TAP TO RATE",
                                                      color: Volt.muted,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const Icon(
                                                Icons.rate_review_outlined,
                                                color: Volt.volt,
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
              backgroundColor: Volt.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Volt.rCard),
                side: const BorderSide(color: Volt.hairline),
              ),
              title: VoltTitle("RATE $playerName", size: 26),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const VoltEyebrow(
                    "SPORTSMANSHIP RATING (REQUIRED)",
                    color: Volt.muted,
                  ),
                  const VoltGap(h: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(5, (index) {
                      final active = index < selectedRating;
                      return GestureDetector(
                        onTap: () => setState(() => selectedRating = index + 1),
                        child: Icon(
                          active ? Icons.star_rounded : Icons.star_outline_rounded,
                          color: active ? Volt.volt : Volt.muted,
                          size: 38,
                        ),
                      );
                    }),
                  ),
                  const VoltGap(h: 20),
                  VoltField(
                    controller: commentController,
                    hint: "LEAVE A COMMENT",
                    maxLines: 3,
                  ),
                  if (selectedRating == 0 && isSubmitting)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        "SELECT A STAR RATING.",
                        style: Volt.body(
                          size: 11.5,
                          color: Volt.red,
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
                      child: VoltButton(
                        "CANCEL",
                        variant: VoltButtonVariant.ghost,
                        height: 44,
                        onTap: () => Navigator.pop(context),
                      ),
                    ),
                    const VoltGap(w: 10),
                    Expanded(
                      child: VoltButton(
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
                                        style: Volt.body(
                                          size: 12.5,
                                          color: Volt.ink,
                                          weight: FontWeight.w800,
                                        ),
                                      ),
                                      backgroundColor: Volt.green,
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
