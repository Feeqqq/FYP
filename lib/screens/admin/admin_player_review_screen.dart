import 'package:flutter/material.dart';

import '../../data/review_repository.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';

class AdminPlayerReviewScreen extends StatefulWidget {
  const AdminPlayerReviewScreen({super.key});

  @override
  State<AdminPlayerReviewScreen> createState() => _AdminPlayerReviewScreenState();
}

class _AdminPlayerReviewScreenState extends State<AdminPlayerReviewScreen> {
  late Stream<List<Map<String, dynamic>>> _pendingReportsStream;

  @override
  void initState() {
    super.initState();
    _pendingReportsStream = ReviewRepository.watchPendingReports();
  }

  void _retryReports() {
    setState(() {
      _pendingReportsStream = ReviewRepository.watchPendingReports();
    });
  }

  // MODERATION ENGINE
  Future<void> _takeAction(
    String reportId,
    String targetUserId,
    String actionType,
  ) async {
    final String titleText = actionType == 'SUSPEND'
        ? 'Suspend player?'
        : actionType == 'WARN'
            ? 'Warn player?'
            : 'Dismiss report?';
    final String confirmationText = actionType == 'SUSPEND'
        ? "Suspend this player's account immediately?"
        : actionType == 'WARN'
            ? 'Send a formal warning to this player?'
            : 'Dismiss this report as invalid?';

    final bool confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            final isSuspend = actionType == 'SUSPEND';
            return AlertDialog(
              title: UiTitle(
                titleText,
                size: 18,
                color: isSuspend ? Ui.red : Ui.ink,
              ),
              content: Text(
                confirmationText,
                style: Ui.body(size: 13, color: Ui.muted),
              ),
              actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              actions: [
                UiButton(
                  'Cancel',
                  variant: UiButtonVariant.ghost,
                  height: 40,
                  expand: false,
                  onTap: () => Navigator.pop(context, false),
                ),
                UiButton(
                  'Confirm',
                  variant: isSuspend ? UiButtonVariant.dark : UiButtonVariant.primary,
                  height: 40,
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
                'Action logged: $actionType',
                style: Ui.body(size: 13, color: Ui.green, weight: FontWeight.w500),
              ),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Error: $e',
                style: Ui.body(size: 13, color: Ui.red, weight: FontWeight.w500),
              ),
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
      backgroundColor: Ui.canvas,
      body: UiBackground(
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
                          Ui.pagePad,
                          14,
                          Ui.pagePad,
                          0,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (canPop) ...[
                              UiIconButton(
                                Icons.arrow_back,
                                onTap: () => Navigator.pop(context),
                              ),
                              const UiGap(w: 12),
                            ],
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  UiEyebrow('Conduct'),
                                  UiGap(h: 4),
                                  UiTitle('Tribunal', size: 24),
                                ],
                              ),
                            ),
                            UiTag(
                              '${pendingReports.length} open',
                              tone: pendingReports.isEmpty
                                  ? UiTagTone.neutral
                                  : UiTagTone.red,
                            ),
                          ],
                        ),
                      ),

                      const UiGap(h: 16),

                      // Notice banner
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                        child: UiPanel(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.gavel_outlined,
                                color: Ui.muted,
                                size: 18,
                              ),
                              const UiGap(w: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Action required',
                                      style: Ui.body(
                                        size: 12,
                                        color: Ui.ink,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    const UiGap(h: 2),
                                    Text(
                                      'Review poor player ratings (2 stars or below).',
                                      style: Ui.body(size: 12, color: Ui.muted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const UiGap(h: 16),

                      // Reports feed
                      Expanded(
                        child: snapshot.hasError
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: Ui.pagePad,
                                ),
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: UiErrorBanner(
                                    message: "Couldn't load reports",
                                    detail: 'Check your connection and try again.',
                                    onRetry: _retryReports,
                                  ),
                                ),
                              )
                            : snapshot.connectionState == ConnectionState.waiting
                                ? _buildSkeletonList()
                                : pendingReports.isEmpty
                                    ? const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: Ui.pagePad,
                                          vertical: 8,
                                        ),
                                        child: UiEmptyState(
                                          title: 'No pending reports',
                                          message: 'All conduct cases have been resolved.',
                                        ),
                                      )
                                    : ListView.separated(
                                        padding: const EdgeInsets.fromLTRB(
                                          Ui.pagePad,
                                          0,
                                          Ui.pagePad,
                                          24,
                                        ),
                                        itemCount: pendingReports.length,
                                        separatorBuilder: (_, _) =>
                                            const Divider(color: Ui.hairline, height: 1),
                                        itemBuilder: (context, index) {
                                          final data = pendingReports[index];
                                          return _buildReportRow(
                                            data['id'].toString(),
                                            data,
                                            isFirst: index == 0,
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

  Widget _buildSkeletonList() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 0, Ui.pagePad, 24),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(
              top: index == 0
                  ? const BorderSide(color: Ui.hairline)
                  : BorderSide.none,
              bottom: const BorderSide(color: Ui.hairline),
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  UiSkeleton(width: 34, height: 34, radius: 17),
                  UiGap(w: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiSkeleton(width: 140, height: 12),
                        UiGap(h: 6),
                        UiSkeleton(width: 100, height: 10),
                      ],
                    ),
                  ),
                  UiGap(w: 12),
                  UiSkeleton(width: 36, height: 16),
                ],
              ),
              UiGap(h: 10),
              UiSkeleton(height: 11),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReportRow(
    String reportId,
    Map<String, dynamic> data, {
    required bool isFirst,
  }) {
    final String reportedEmail = (data['reportedUserEmail'] ?? 'Unknown player').toString();
    final String targetUserId = (data['reportedUserId'] ?? '').toString();
    final String reason =
        (data['reason'] ?? 'No reason provided by reviewer.').toString();
    final int rating = ((data['rating'] as num?) ?? 1).toInt();
    final String matchContext = (data['matchFieldName'] ?? 'Unknown match').toString();
    final String displayName = reportedEmail.split('@')[0];
    final String initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : '?';
    final Color ratingColor = rating <= 2 ? Ui.red : Ui.ink;

    return Container(
      decoration: isFirst
          ? const BoxDecoration(
              border: Border(top: BorderSide(color: Ui.hairline)),
            )
          : null,
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              UiAvatar(initial, size: 34),
              const UiGap(w: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ui.display(size: 16),
                    ),
                    const UiGap(h: 2),
                    Text(
                      'Match · $matchContext',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ui.body(size: 12, color: Ui.muted),
                    ),
                  ],
                ),
              ),
              const UiGap(w: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  UiNumber(rating.toString(), size: 18, color: ratingColor),
                  const UiGap(w: 3),
                  Icon(Icons.star_rounded, color: ratingColor, size: 16),
                ],
              ),
            ],
          ),
          const UiGap(h: 10),
          Text(
            reason,
            style: Ui.body(size: 13, color: Ui.ink),
          ),
          const UiGap(h: 12),
          Row(
            children: [
              UiButton(
                'Warn',
                variant: UiButtonVariant.ghost,
                height: 36,
                expand: false,
                onTap: () => _takeAction(reportId, targetUserId, 'WARN'),
              ),
              const UiGap(w: 8),
              UiButton(
                'Suspend',
                variant: UiButtonVariant.dark,
                height: 36,
                expand: false,
                onTap: () => _takeAction(reportId, targetUserId, 'SUSPEND'),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => _takeAction(reportId, targetUserId, 'DISMISS'),
                style: TextButton.styleFrom(
                  foregroundColor: Ui.muted,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Dismiss'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
