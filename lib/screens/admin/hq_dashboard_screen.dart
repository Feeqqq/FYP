import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/field_repository.dart';
import '../../data/notification_repository.dart';
import '../../data/match_repository.dart';
import '../../data/profile_repository.dart';
import '../../data/review_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/ui.dart';
import '../../utils/notification_service.dart';
import '../../widgets/ui.dart';
import '../login_screen.dart';

class HQDashboardScreen extends StatefulWidget {
  final JomBolaUser user;

  const HQDashboardScreen({super.key, required this.user});

  @override
  State<HQDashboardScreen> createState() => _HQDashboardScreenState();
}

class _HQDashboardScreenState extends State<HQDashboardScreen> {
  int _activeTab = 0;
  bool _isProcessing = false;

  // TRIBUNAL SEARCH ENGINE STATE
  String _userSearchQuery = "";

  // Broadcast state
  final _broadcastTitleController = TextEditingController();
  final _broadcastMsgController = TextEditingController();
  final _userSearchController = TextEditingController();
  String _broadcastTarget = "ALL";

  late Stream<List<Map<String, dynamic>>> _pendingFieldsStream;
  late Stream<List<Map<String, dynamic>>> _allUsersStream;
  late Stream<List<Map<String, dynamic>>> _unpaidPayoutsStream;
  late Stream<List<Map<String, dynamic>>> _pendingReportsStream;

  @override
  void initState() {
    super.initState();
    _pendingFieldsStream = FieldRepository.watchPendingFields();
    _allUsersStream = ProfileRepository.watchAllUsers();
    _unpaidPayoutsStream = MatchRepository.watchUnpaidEnded();
    _pendingReportsStream = ReviewRepository.watchPendingReports();
  }

  void _retryPendingFields() {
    setState(() {
      _pendingFieldsStream = FieldRepository.watchPendingFields();
    });
  }

  void _retryAllUsers() {
    setState(() {
      _allUsersStream = ProfileRepository.watchAllUsers();
    });
  }

  @override
  void dispose() {
    _broadcastTitleController.dispose();
    _broadcastMsgController.dispose();
    _userSearchController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {Color color = Ui.ink}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: Ui.body(size: 13, color: color, weight: FontWeight.w500),
        ),
      ),
    );
  }

  // ==========================================
  // CORE 1: THE GATEKEEPER
  // ==========================================
  Future<void> _launchGPS(BuildContext context, String? mapLink) async {
    if (mapLink == null || mapLink.isEmpty) {
      _showSnack('No GPS link provided.', color: Ui.red);
      return;
    }
    final Uri url = Uri.parse(mapLink);
    final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      _showSnack('Invalid link format.', color: Ui.red);
    }
  }

  Future<void> _processApplication(
    String fieldDocId,
    String ownerEmail,
    String arenaName,
    bool isApproved,
  ) async {
    setState(() => _isProcessing = true);

    try {
      if (isApproved) {
        await FieldRepository.updateField(fieldDocId, {
          'isApproved': true,
          'approvedAt': DateTime.now().toUtc().toIso8601String(),
          'approvedBy': widget.user.email,
        });

        final owner = await ProfileRepository.findByEmail(ownerEmail);
        if (owner != null) {
          final targetUserId = owner.uid;
          await ProfileRepository.updateUser(targetUserId, {'role': 'field_owner'});

          await NotificationService.sendInAppNotification(
            targetUserId: targetUserId,
            type: 'SYSTEM',
            title: 'ARENA AUTHORIZED',
            message: 'HQ has verified $arenaName. You are cleared to host matches.',
          );
        }
      } else {
        await FieldRepository.deleteField(fieldDocId);
      }

      if (mounted) {
        _showSnack(
          isApproved ? 'New field has been added.' : 'Application rejected.',
          color: isApproved ? Ui.green : Ui.red,
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnack('System error: $e', color: Ui.red);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // ==========================================
  // CORE 2: THE MEGAPHONE
  // ==========================================
  Future<void> _fireBroadcast() async {
    if (_broadcastTitleController.text.isEmpty || _broadcastMsgController.text.isEmpty) {
      _showSnack('Fill all information before broadcasting.');
      return;
    }
    setState(() => _isProcessing = true);

    try {
      String? roleFilter;
      if (_broadcastTarget == "PLAYERS") roleFilter = 'player';
      if (_broadcastTarget == "OWNERS") roleFilter = 'field_owner';

      final users = await ProfileRepository.getAllUsers(role: roleFilter);
      final title = _broadcastTitleController.text.trim().toUpperCase();
      final message = _broadcastMsgController.text.trim();

      int count = 0;
      for (final user in users) {
        await NotificationRepository.sendInAppNotification(
          targetUserId: user['id'].toString(),
          type: 'SYSTEM',
          title: title,
          message: message,
        );
        count++;
        if (count >= 490) break;
      }

      _broadcastTitleController.clear();
      _broadcastMsgController.clear();

      if (mounted) {
        _showSnack('Broadcast sent to $count users.', color: Ui.green);
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Broadcast failed: $e', color: Ui.red);
      }
    }
    if (mounted) setState(() => _isProcessing = false);
  }

  // ==========================================
  // CORE 3: THE TRIBUNAL
  // ==========================================
  Future<void> _toggleUserBan(String uid, bool isCurrentlyBanned) async {
    try {
      await ProfileRepository.updateUser(uid, {'isBanned': !isCurrentlyBanned});
      if (mounted) {
        _showSnack(
          !isCurrentlyBanned ? 'User suspended.' : 'User reinstated.',
          color: !isCurrentlyBanned ? Ui.red : Ui.green,
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnack('Error: $e', color: Ui.red);
      }
    }
  }

  // ==========================================
  // UI RENDERING
  // ==========================================
  @override
  Widget build(BuildContext context) {
    final adminInitial = widget.user.email.isNotEmpty
        ? widget.user.email[0].toUpperCase()
        : 'A';

    return Scaffold(
      backgroundColor: Ui.canvas,
      body: UiBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Column(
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
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UiEyebrow('Admin'),
                              UiGap(h: 4),
                              UiTitle('Overview', size: 24),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            UiAvatar(adminInitial, size: 32),
                            const UiGap(w: 8),
                            UiIconButton(
                              Icons.logout,
                              onTap: () async {
                                await AuthService.signOut();
                                if (context.mounted) {
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(builder: (_) => LoginScreen()),
                                    (route) => false,
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const UiGap(h: 16),

                  // 3-KPI Band
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                    child: _buildKpiBand(),
                  ),

                  const UiGap(h: 20),

                  // Filter chip tab selector
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                    child: Row(
                      children: [
                        _buildTab(0, 'Arenas'),
                        const UiGap(w: 8),
                        _buildTab(1, 'Broadcast'),
                        const UiGap(w: 8),
                        _buildTab(2, 'Users'),
                      ],
                    ),
                  ),

                  const UiGap(h: 14),

                  // Active tab content
                  Expanded(
                    child: _activeTab == 0
                        ? _buildArenaQueue()
                        : _activeTab == 1
                            ? _buildMegaphone()
                            : _buildTribunal(),
                  ),

                  // Footer counts
                  _buildFooterCounts(),
                ],
              ),

              if (_isProcessing)
                Container(
                  color: Ui.canvas.withValues(alpha: 0.85),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          color: Ui.ink,
                          strokeWidth: 2,
                        ),
                        const UiGap(h: 12),
                        Text(
                          'Processing...',
                          style: Ui.body(size: 13, color: Ui.muted),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiBand() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _allUsersStream,
      builder: (context, usersSnap) {
        final users = usersSnap.data ?? const [];
        final totalUsers = usersSnap.hasData ? users.length.toString() : '—';
        final playersCount = usersSnap.hasData
            ? users
                .where((u) => (u['role'] ?? 'player').toString().toLowerCase() == 'player')
                .length
                .toString()
            : '—';

        return StreamBuilder<List<Map<String, dynamic>>>(
          stream: _pendingFieldsStream,
          builder: (context, fieldsSnap) {
            final pendingCount =
                fieldsSnap.hasData ? (fieldsSnap.data ?? const []).length.toString() : '—';

            return UiPanel(
              padding: EdgeInsets.zero,
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(child: _buildKpiCell(totalUsers, 'Users', Ui.ink)),
                    const VerticalDivider(width: 1, thickness: 1, color: Ui.hairline),
                    Expanded(child: _buildKpiCell(playersCount, 'Players', Ui.ink)),
                    const VerticalDivider(width: 1, thickness: 1, color: Ui.hairline),
                    Expanded(child: _buildKpiCell(pendingCount, 'Pending', Ui.volt)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildKpiCell(String value, String label, Color valueColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UiNumber(value, size: 20, color: valueColor),
          const UiGap(h: 3),
          Text(
            label,
            style: Ui.body(size: 11, color: Ui.muted, weight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterCounts() {
    return Container(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 11, Ui.pagePad, 12),
      decoration: const BoxDecoration(
        color: Ui.canvas,
        border: Border(top: BorderSide(color: Ui.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _unpaidPayoutsStream,
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;
              return _buildFooterStat('Payouts', '$count', 'pending');
            },
          ),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _pendingReportsStream,
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;
              return _buildFooterStat('Tribunal', '$count', 'open');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFooterStat(String prefix, String count, String suffix) {
    return RichText(
      text: TextSpan(
        style: Ui.body(size: 12, color: Ui.muted),
        children: [
          TextSpan(text: '$prefix · '),
          TextSpan(
            text: count,
            style: Ui.body(size: 12, color: Ui.ink, weight: FontWeight.w600),
          ),
          TextSpan(text: ' $suffix'),
        ],
      ),
    );
  }

  Widget _buildTab(int index, String label) {
    return UiChip(
      label,
      selected: _activeTab == index,
      onTap: () => setState(() => _activeTab = index),
    );
  }

  // ==========================================
  // TAB 1: THE ARENA QUEUE UI
  // ==========================================
  Widget _buildArenaQueue() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: _pendingFieldsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 20),
            child: Align(
              alignment: Alignment.topCenter,
              child: UiErrorBanner(
                message: "Couldn't load applications",
                detail: 'Check your connection and try again.',
                onRetry: _retryPendingFields,
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return _buildSkeletonRows();
        }

        final requests = snapshot.data ?? [];

        return ListView(
          padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 20),
          children: [
            UiSectionHeader(
              'Field approvals',
              trailing: '${requests.length} waiting',
            ),
            const UiGap(h: 10),
            if (requests.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: UiEmptyState(
                  title: 'No pending arenas',
                  message: 'All venue applications have been reviewed.',
                ),
              )
            else ...[
              const Divider(color: Ui.hairline, height: 1),
              ...requests.map(
                (data) => _buildApplicationRow(data, data['id'].toString()),
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSkeletonRows({int count = 3}) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 20),
      itemCount: count,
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
          child: const Row(
            children: [
              UiSkeleton(width: 34, height: 34, radius: 17),
              UiGap(w: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiSkeleton(width: 160, height: 12),
                    UiGap(h: 8),
                    UiSkeleton(width: 110, height: 10),
                  ],
                ),
              ),
              UiGap(w: 12),
              UiSkeleton(width: 52, height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildApplicationRow(Map<String, dynamic> data, String fieldDocId) {
    final String ownerEmail = data['ownerEmail'] ?? 'No email';
    final String arenaName = data['fieldName'] ?? 'Unnamed arena';
    final String location = data['location'] ?? 'No location specified';
    final String mapLink = data['mapLink'] ?? '';
    final List facilities = data['facilities'] ?? [];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Ui.hairline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      arenaName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Ui.display(size: 17),
                    ),
                    const UiGap(h: 3),
                    Text(
                      '$ownerEmail · $location',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Ui.body(size: 12, color: Ui.muted),
                    ),
                  ],
                ),
              ),
              const UiGap(w: 10),
              const UiTag('Pending', tone: UiTagTone.orange),
            ],
          ),
          const UiGap(h: 10),
          Row(
            children: [
              InkWell(
                onTap: () => _launchGPS(context, mapLink),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: Ui.muted,
                        size: 14,
                      ),
                      const UiGap(w: 4),
                      Text(
                        'Verify GPS link',
                        style: Ui.body(
                          size: 12,
                          color: Ui.ink,
                          weight: FontWeight.w500,
                        ).copyWith(decoration: TextDecoration.underline),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (facilities.isNotEmpty) ...[
            const UiGap(h: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: facilities
                  .map((f) => UiTag(f.toString(), tone: UiTagTone.neutral))
                  .toList(),
            ),
          ],
          const UiGap(h: 12),
          Row(
            children: [
              Expanded(
                child: UiButton(
                  'Approve',
                  height: 40,
                  onTap: () => _processApplication(fieldDocId, ownerEmail, arenaName, true),
                ),
              ),
              const UiGap(w: 8),
              Expanded(
                child: UiButton(
                  'Reject',
                  variant: UiButtonVariant.ghost,
                  height: 40,
                  onTap: () => _processApplication(fieldDocId, ownerEmail, arenaName, false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 2: THE MEGAPHONE UI
  // ==========================================
  Widget _buildMegaphone() {
    final audienceLabel = _broadcastTarget == 'ALL'
        ? 'All users'
        : _broadcastTarget == 'PLAYERS'
            ? 'Players'
            : 'Owners';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UiSectionHeader('Broadcast', trailing: audienceLabel),
          const UiGap(h: 12),
          UiCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UiTitle('System notification', size: 18),
                const UiGap(h: 4),
                Text(
                  'Push a direct notification to user devices.',
                  style: Ui.body(size: 12, color: Ui.muted),
                ),
                const UiGap(h: 16),
                Text(
                  'Target audience',
                  style: Ui.body(size: 12, color: Ui.muted, weight: FontWeight.w500),
                ),
                const UiGap(h: 6),
                UiSegmented<String>(
                  options: const ['ALL', 'PLAYERS', 'OWNERS'],
                  value: _broadcastTarget,
                  labelOf: (v) => v == 'ALL'
                      ? 'All'
                      : v == 'PLAYERS'
                          ? 'Players'
                          : 'Owners',
                  onChanged: (v) => setState(() => _broadcastTarget = v),
                ),
                const UiGap(h: 14),
                Text(
                  'Title',
                  style: Ui.body(size: 12, color: Ui.muted, weight: FontWeight.w500),
                ),
                const UiGap(h: 6),
                UiField(
                  controller: _broadcastTitleController,
                  hint: 'e.g. Server maintenance',
                  icon: Icons.campaign_outlined,
                  textCapitalization: TextCapitalization.sentences,
                ),
                const UiGap(h: 14),
                Text(
                  'Message',
                  style: Ui.body(size: 12, color: Ui.muted, weight: FontWeight.w500),
                ),
                const UiGap(h: 6),
                UiField(
                  controller: _broadcastMsgController,
                  hint: 'Type your announcement here...',
                  maxLines: 4,
                ),
                const UiGap(h: 16),
                UiButton(
                  'Send broadcast',
                  height: 44,
                  arrow: true,
                  onTap: _fireBroadcast,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 3: THE TRIBUNAL UI
  // ==========================================
  Widget _buildTribunal() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Ui.pagePad, 4, Ui.pagePad, 12),
          child: UiField(
            controller: _userSearchController,
            hint: 'Search users by email...',
            icon: Icons.search,
            onChanged: (val) => setState(() => _userSearchQuery = val.toLowerCase()),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _allUsersStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(Ui.pagePad, 0, Ui.pagePad, 20),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: UiErrorBanner(
                      message: "Couldn't load users",
                      detail: 'Check your connection and try again.',
                      onRetry: _retryAllUsers,
                    ),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return _buildSkeletonRows(count: 5);
              }

              final allUsers = snapshot.data ?? [];
              final filteredUsers = allUsers.where((data) {
                final email = (data['email'] ?? '').toString().toLowerCase();
                return email.contains(_userSearchQuery);
              }).toList();

              if (filteredUsers.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.fromLTRB(Ui.pagePad, 8, Ui.pagePad, 20),
                  child: UiEmptyState(
                    title: _userSearchQuery.isEmpty
                        ? 'No users found'
                        : 'No matching users',
                    message: _userSearchQuery.isEmpty
                        ? 'Registered accounts will appear here.'
                        : 'No accounts match "$_userSearchQuery".',
                    actionLabel: _userSearchQuery.isNotEmpty ? 'Clear search' : null,
                    onAction: _userSearchQuery.isNotEmpty
                        ? () {
                            _userSearchController.clear();
                            setState(() => _userSearchQuery = '');
                          }
                        : null,
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(Ui.pagePad, 0, Ui.pagePad, 20),
                itemCount: filteredUsers.length,
                separatorBuilder: (_, _) => const Divider(color: Ui.hairline, height: 1),
                itemBuilder: (context, index) {
                  final data = filteredUsers[index];
                  final bool isBanned = data['isBanned'] ?? false;
                  final String rawRole =
                      (data['role'] ?? 'player').toString().toUpperCase();
                  final String email = (data['email'] ?? 'Unknown').toString();
                  final String initial = email.isNotEmpty ? email[0].toUpperCase() : '?';

                  return Container(
                    decoration: index == 0
                        ? const BoxDecoration(
                            border: Border(top: BorderSide(color: Ui.hairline)),
                          )
                        : null,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Opacity(
                          opacity: isBanned ? 0.5 : 1,
                          child: UiAvatar(initial, size: 34),
                        ),
                        const UiGap(w: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Ui.body(
                                  size: 14,
                                  color: isBanned ? Ui.muted : Ui.ink,
                                  weight: FontWeight.w500,
                                ).copyWith(
                                  decoration:
                                      isBanned ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              const UiGap(h: 5),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: _buildUserBadges(rawRole, isBanned: isBanned),
                              ),
                            ],
                          ),
                        ),
                        const UiGap(w: 8),
                        Switch(
                          value: isBanned,
                          onChanged: (val) =>
                              _toggleUserBan(data['id'].toString(), !val),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  List<Widget> _buildUserBadges(String role, {required bool isBanned}) {
    final List<Widget> badges = [
      const UiTag('Player', tone: UiTagTone.blue),
    ];

    if (role == 'FIELD_OWNER') {
      badges.add(const UiTag('Field owner', tone: UiTagTone.orange));
    } else if (role == 'STAFF') {
      badges.add(const UiTag('Staff', tone: UiTagTone.volt));
    } else if (role == 'ADMIN') {
      badges.add(const UiTag('Admin', tone: UiTagTone.volt));
    }

    if (isBanned) {
      badges.add(const UiTag('Suspended', tone: UiTagTone.red));
    }

    return badges;
  }
}
