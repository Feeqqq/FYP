import 'package:flutter/material.dart';

import '../../data/review_repository.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';

class AdminPlayerReviewScreen extends StatefulWidget {
  const AdminPlayerReviewScreen({super.key});

  @override
  State<AdminPlayerReviewScreen> createState() => _AdminPlayerReviewScreenState();
}

class _AdminPlayerReviewScreenState extends State<AdminPlayerReviewScreen> {
  late final Stream<List<Map<String, dynamic>>> _pendingReportsStream;

  @override
  void initState() {
    super.initState();
    _pendingReportsStream = ReviewRepository.watchPendingReports();
  }

  // MODERATION ENGINE
  Future<void> _takeAction(
    String reportId,
    String targetUserId,
    String actionType,
  ) async {
    final String confirmationText = actionType == 'SUSPEND'
        ? "Suspend this player's account immediately?"
        : actionType == 'WARN'
            ? "Send a formal warning to this player?"
            : "Dismiss this report as invalid?";

    final bool confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            final isSuspend = actionType == 'SUSPEND';
            return AlertDialog(
              backgroundColor: Volt.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(Volt.rCard),
                side: const BorderSide(color: Volt.hairlineStrong),
              ),
              title: VoltTitle(
                "$actionType PLAYER?",
                size: 26,
                color: isSuspend ? Volt.red : Volt.ink,
              ),
              content: Text(
                confirmationText,
                style: Volt.body(size: 13.5, color: Volt.muted),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              actions: [
                VoltButton(
                  "CANCEL",
                  variant: VoltButtonVariant.ghost,
                  height: 44,
                  expand: false,
                  onTap: () => Navigator.pop(context, false),
                ),
                if (isSuspend)
                  _buildDangerPillButton(
                    "CONFIRM",
                    height: 44,
                    expand: false,
                    onTap: () => Navigator.pop(context, true),
                  )
                else
                  VoltButton(
                    "CONFIRM",
                    height: 44,
                    expand: false,
                    onTap: () => Navigator.pop(context, true),
                  ),
              ],
            );
          },
        ) ??
        false;

    if (confirm) {
      try {
        await ReviewRepository.resolveReport(
          reportId: reportId,
          action: actionType,
          targetUserId: targetUserId.isEmpty ? null : targetUserId,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "ACTION LOGGED: $actionType",
                style: Volt.body(size: 12.5, color: Volt.ink, weight: FontWeight.w800),
              ),
              backgroundColor: Volt.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "ERROR: $e",
                style: Volt.body(size: 12.5, color: Volt.ink, weight: FontWeight.w800),
              ),
              backgroundColor: Volt.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.canPop(context);

    return Scaffold(
      backgroundColor: Volt.canvas,
      body: VoltBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _pendingReportsStream,
                builder: (context, snapshot) {
                  final pendingReports = snapshot.data ?? [];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Volt.pagePad,
                          14,
                          Volt.pagePad,
                          0,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (canPop) ...[
                              VoltIconButton(
                                Icons.arrow_back,
                                onTap: () => Navigator.pop(context),
                              ),
                              const VoltGap(w: 12),
                            ],
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  VoltEyebrow("HQ · CONDUCT"),
                                  VoltGap(h: 6),
                                  VoltTitle("TRIBUNAL", size: 38),
                                ],
                              ),
                            ),
                            VoltTag(
                              "${pendingReports.length} OPEN",
                              tone: pendingReports.isEmpty
                                  ? VoltTagTone.neutral
                                  : VoltTagTone.red,
                            ),
                          ],
                        ),
                      ),

                      const VoltGap(h: 16),

                      // Notice banner
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Volt.pagePad),
                        child: VoltPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: Volt.red.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(11),
                                  border: Border.all(
                                    color: Volt.red.withValues(alpha: 0.45),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.gavel_outlined,
                                  color: Volt.red,
                                  size: 18,
                                ),
                              ),
                              const VoltGap(w: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const VoltEyebrow("ACTION REQUIRED", color: Volt.red),
                                    const VoltGap(h: 3),
                                    Text(
                                      "Review poor player ratings (2 stars or below).",
                                      style: Volt.body(
                                        size: 12.5,
                                        color: Volt.muted,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const VoltGap(h: 14),

                      // Reports feed
                      Expanded(
                        child: snapshot.hasError
                            ? Center(
                                child: Text(
                                  "DATABASE ERROR",
                                  style: Volt.body(
                                    size: 13,
                                    color: Volt.red,
                                    weight: FontWeight.w800,
                                  ),
                                ),
                              )
                            : snapshot.connectionState == ConnectionState.waiting
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Volt.volt,
                                      strokeWidth: 3,
                                    ),
                                  )
                                : pendingReports.isEmpty
                                    ? Center(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: Volt.pagePad,
                                          ),
                                          child: VoltPanel(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 40,
                                              horizontal: 24,
                                            ),
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.verified_user_outlined,
                                                  size: 52,
                                                  color: Volt.hairlineStrong,
                                                ),
                                                const VoltGap(h: 14),
                                                const VoltTitle(
                                                  "NO PENDING REPORTS.",
                                                  size: 22,
                                                  color: Volt.muted,
                                                  align: TextAlign.center,
                                                ),
                                                const VoltGap(h: 6),
                                                Text(
                                                  "All conduct cases have been resolved.",
                                                  style: Volt.body(
                                                    size: 13,
                                                    color: Volt.muted,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      )
                                    : ListView.builder(
                                        padding: const EdgeInsets.fromLTRB(
                                          Volt.pagePad,
                                          0,
                                          Volt.pagePad,
                                          24,
                                        ),
                                        itemCount: pendingReports.length,
                                        itemBuilder: (context, index) {
                                          final data = pendingReports[index];
                                          return _buildReportCard(
                                            data['id'].toString(),
                                            data,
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
        ),
      ),
    );
  }

  Widget _buildReportCard(String reportId, Map<String, dynamic> data) {
    final String reportedEmail = (data['reportedUserEmail'] ?? 'Unknown Player').toString();
    final String targetUserId = (data['reportedUserId'] ?? '').toString();
    final String reason =
        (data['reason'] ?? 'No reason provided by reviewer.').toString();
    final int rating = ((data['rating'] as num?) ?? 1).toInt();
    final String matchContext = (data['matchFieldName'] ?? 'Unknown Match').toString();
    final String displayName = reportedEmail.split('@')[0].toUpperCase();
    final String initial = displayName.isNotEmpty ? displayName[0] : '?';
    final Color ratingColor = rating <= 1 ? Volt.red : Volt.heat;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: VoltCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                VoltAvatar(initial, color: rating <= 1 ? Volt.red : Volt.heatTint, size: 40),
                const VoltGap(w: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      VoltTitle(displayName, size: 22),
                      const VoltGap(h: 4),
                      Text(
                        "MATCH · ${matchContext.toUpperCase()}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Volt.body(
                          size: 10.5,
                          color: Volt.muted,
                          weight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const VoltGap(w: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: ratingColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(Volt.rInner),
                    border: Border.all(color: ratingColor.withValues(alpha: 0.45)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      VoltNumber(rating.toString(), size: 28, color: ratingColor),
                      const VoltGap(w: 4),
                      Icon(Icons.star, color: ratingColor, size: 16),
                    ],
                  ),
                ),
              ],
            ),
            const VoltGap(h: 14),
            VoltPanel(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const VoltEyebrow("REVIEWER COMMENTS", color: Volt.muted),
                  const VoltGap(h: 6),
                  Text(
                    '"$reason"',
                    style: Volt.body(
                      size: 13.5,
                      color: Volt.ink,
                      weight: FontWeight.w500,
                    ).copyWith(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            const VoltGap(h: 14),
            Row(
              children: [
                Expanded(
                  child: VoltButton(
                    "DISMISS",
                    variant: VoltButtonVariant.ghost,
                    height: 44,
                    onTap: () => _takeAction(reportId, targetUserId, 'DISMISS'),
                  ),
                ),
                const VoltGap(w: 8),
                Expanded(
                  child: VoltButton(
                    "WARN",
                    variant: VoltButtonVariant.dark,
                    height: 44,
                    onTap: () => _takeAction(reportId, targetUserId, 'WARN'),
                  ),
                ),
                const VoltGap(w: 8),
                Expanded(
                  child: _buildDangerPillButton(
                    "SUSPEND",
                    height: 44,
                    onTap: () => _takeAction(reportId, targetUserId, 'SUSPEND'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDangerPillButton(
    String label, {
    required VoidCallback onTap,
    double height = 44,
    bool expand = true,
  }) {
    final radius = BorderRadius.circular(Volt.rPill);
    return Material(
      color: Volt.red.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: Volt.red.withValues(alpha: 0.55)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          width: expand ? double.infinity : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Center(
              child: Text(
                label.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Volt.body(
                  size: 12.5,
                  color: Volt.red,
                  weight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
