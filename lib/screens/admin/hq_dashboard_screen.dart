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

  // CORE 2: THE MEGAPHONE
  final _broadcastTitleController = TextEditingController();
  final _broadcastMsgController = TextEditingController();
  String _broadcastTarget = "ALL";

  late final Stream<List<Map<String, dynamic>>> _pendingFieldsStream;
  late final Stream<List<Map<String, dynamic>>> _allUsersStream;
  late final Stream<List<Map<String, dynamic>>> _unpaidPayoutsStream;
  late final Stream<List<Map<String, dynamic>>> _pendingReportsStream;

  @override
  void initState() {
    super.initState();
    _pendingFieldsStream = FieldRepository.watchPendingFields();
    _allUsersStream = ProfileRepository.watchAllUsers();
    _unpaidPayoutsStream = MatchRepository.watchUnpaidEnded();
    _pendingReportsStream = ReviewRepository.watchPendingReports();
  }

  @override
  void dispose() {
    _broadcastTitleController.dispose();
    _broadcastMsgController.dispose();
    super.dispose();
  }

  // ==========================================
  // CORE 1: THE GATEKEEPER
  // ==========================================
  Future<void> _launchGPS(BuildContext context, String? mapLink) async {
    if (mapLink == null || mapLink.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "NO GPS LINK PROVIDED.",
            style: Ui.body(size: 12.5, color: Ui.ink, weight: FontWeight.w800),
          ),
          backgroundColor: Ui.red,
        ),
      );
      return;
    }
    final Uri url = Uri.parse(mapLink);
    final launched = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "INVALID LINK FORMAT.",
            style: Ui.body(size: 12.5, color: Ui.ink, weight: FontWeight.w800),
          ),
          backgroundColor: Ui.red,
        ),
      );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isApproved ? "NEW FIELD HAS BEEN ADDED" : "APPLICATION TERMINATED.",
              style: Ui.body(
                size: 12.5,
                color: Ui.ink,
                weight: FontWeight.w800,
              ),
            ),
            backgroundColor: isApproved ? Ui.green : Ui.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "SYSTEM ERROR: $e",
              style: Ui.body(size: 12.5, color: Ui.ink, weight: FontWeight.w800),
            ),
            backgroundColor: Ui.surface2,
          ),
        );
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "FILL ALL INFORMATION BEFORE BROADCASTING.",
            style: Ui.body(size: 12.5, color: Ui.ink, weight: FontWeight.w800),
          ),
          backgroundColor: Ui.surface2,
        ),
      );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "TRANSMISSION SENT TO $count USERS.",
              style: Ui.body(size: 12.5, color: Ui.onVolt, weight: FontWeight.w800),
            ),
            backgroundColor: Ui.volt,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "BROADCAST FAILED: $e",
              style: Ui.body(size: 12.5, color: Ui.ink, weight: FontWeight.w800),
            ),
            backgroundColor: Ui.red,
          ),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              !isCurrentlyBanned ? "USER SUSPENDED." : "USER REINSTATED.",
              style: Ui.body(size: 12.5, color: Ui.ink, weight: FontWeight.w800),
            ),
            backgroundColor: !isCurrentlyBanned ? Ui.red : Ui.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "ERROR: $e",
              style: Ui.body(size: 12.5, color: Ui.ink, weight: FontWeight.w800),
            ),
            backgroundColor: Ui.red,
          ),
        );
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const UiEyebrow('HQ · ADMIN'),
                              const UiGap(h: 6),
                              const UiTitle('COMMAND\nCENTRE', size: 38),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            UiAvatar(adminInitial, color: Ui.squadBlueTint, size: 42),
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

                  const UiGap(h: 16),

                  // Pill tab selector
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                    child: Row(
                      children: [
                        Expanded(child: _buildTab(0, "ARENAS")),
                        const UiGap(w: 8),
                        Expanded(child: _buildTab(1, "BROADCAST")),
                        const UiGap(w: 8),
                        Expanded(child: _buildTab(2, "USERS")),
                      ],
                    ),
                  ),

                  const UiGap(h: 12),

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
                          color: Ui.volt,
                          strokeWidth: 4,
                        ),
                        const UiGap(h: 20),
                        Text(
                          "EXECUTING HQ DIRECTIVE...",
                          style: Ui.eyebrow(color: Ui.ink),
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
                    Expanded(child: _buildKpiCell(totalUsers, 'USERS', Ui.ink)),
                    const VerticalDivider(width: 1, thickness: 1, color: Ui.hairline),
                    Expanded(child: _buildKpiCell(playersCount, 'PLAYERS', Ui.ink)),
                    const VerticalDivider(width: 1, thickness: 1, color: Ui.hairline),
                    Expanded(child: _buildKpiCell(pendingCount, 'PENDING', Ui.volt)),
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
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UiNumber(value, size: 30, color: valueColor),
          const UiGap(h: 5),
          Text(
            label,
            style: Ui.body(
              size: 8.5,
              color: Ui.muted,
              weight: FontWeight.w800,
              letterSpacing: 1.7,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooterCounts() {
    return Container(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 12, Ui.pagePad, 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Ui.hairline)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _unpaidPayoutsStream,
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;
              return _buildFooterStat('PAYOUTS', '$count', 'PENDING');
            },
          ),
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _pendingReportsStream,
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;
              return _buildFooterStat('TRIBUNAL', '$count', 'OPEN');
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFooterStat(String prefix, String count, String suffix) {
    return RichText(
      text: TextSpan(
        style: Ui.body(
          size: 9.5,
          color: Ui.muted,
          weight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
        children: [
          TextSpan(text: '$prefix · '),
          TextSpan(
            text: count,
            style: Ui.body(
              size: 9.5,
              color: Ui.ink,
              weight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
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
      height: 38,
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
          return Center(
            child: Text(
              "DATABASE CONNECTION FAILED.",
              style: Ui.body(size: 13, color: Ui.red, weight: FontWeight.w800),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Ui.volt, strokeWidth: 3),
          );
        }

        final requests = snapshot.data ?? [];

        return ListView(
          padding: const EdgeInsets.fromLTRB(Ui.pagePad, 8, Ui.pagePad, 20),
          children: [
            UiSectionHeader(
              'FIELD APPROVALS',
              trailing: '${requests.length} WAITING',
            ),
            const UiGap(h: 12),
            if (requests.isEmpty)
              UiPanel(
                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.security, size: 52, color: Ui.hairlineStrong),
                    const UiGap(h: 14),
                    const UiTitle(
                      "PERIMETER SECURE.",
                      size: 22,
                      color: Ui.muted,
                      align: TextAlign.center,
                    ),
                    const UiGap(h: 6),
                    Text(
                      "No pending arena applications.",
                      style: Ui.body(size: 13, color: Ui.muted),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else
              ...requests.map(
                (data) => _buildApplicationCard(data, data['id'].toString()),
              ),
          ],
        );
      },
    );
  }

  Widget _buildApplicationCard(Map<String, dynamic> data, String fieldDocId) {
    final String ownerEmail = data['ownerEmail'] ?? 'NO EMAIL';
    final String arenaName = data['fieldName'] ?? 'UNNAMED ARENA';
    final String location = data['location'] ?? 'NO LOCATION SPECIFIED';
    final String mapLink = data['mapLink'] ?? '';
    final List facilities = data['facilities'] ?? [];

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: UiCard(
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
                      UiTitle(arenaName, size: 21),
                      const UiGap(h: 5),
                      Text(
                        'OWNER · ${ownerEmail.toUpperCase()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ui.body(
                          size: 10.5,
                          color: Ui.muted,
                          weight: FontWeight.w700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                const UiGap(w: 10),
                const UiTag('PENDING', tone: UiTagTone.orange),
              ],
            ),
            const UiGap(h: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 15, color: Ui.muted),
                const UiGap(w: 6),
                Expanded(
                  child: Text(
                    location.toUpperCase(),
                    style: Ui.body(
                      size: 10.5,
                      color: Ui.muted,
                      weight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            const UiGap(h: 12),
            Material(
              color: Ui.squadBlueDim,
              shape: const StadiumBorder(
                side: BorderSide(color: Ui.squadBlue),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _launchGPS(context, mapLink),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.radar, color: Ui.squadBlueTint, size: 14),
                      const UiGap(w: 6),
                      Text(
                        "VERIFY GPS LINK",
                        style: Ui.body(
                          color: Ui.squadBlueTint,
                          weight: FontWeight.w800,
                          size: 10,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (facilities.isNotEmpty) ...[
              const UiGap(h: 12),
              const Divider(color: Ui.hairline, height: 1),
              const UiGap(h: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: facilities
                    .map((f) => UiTag(f.toString(), tone: UiTagTone.neutral))
                    .toList(),
              ),
            ],
            const UiGap(h: 14),
            Row(
              children: [
                Expanded(
                  child: UiButton(
                    "APPROVE",
                    height: 44,
                    onTap: () => _processApplication(fieldDocId, ownerEmail, arenaName, true),
                  ),
                ),
                const UiGap(w: 8),
                Expanded(
                  child: UiButton(
                    "REJECT",
                    variant: UiButtonVariant.ghost,
                    height: 44,
                    onTap: () => _processApplication(fieldDocId, ownerEmail, arenaName, false),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ==========================================
  // TAB 2: THE MEGAPHONE UI
  // ==========================================
  Widget _buildMegaphone() {
    final audienceLabel = _broadcastTarget == 'ALL' ? 'ALL USERS' : _broadcastTarget;
    final buttonLabel =
        _broadcastTarget == 'ALL' ? 'SEND TO ALL' : 'SEND TO $_broadcastTarget';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Ui.pagePad, 8, Ui.pagePad, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UiSectionHeader('BROADCAST', trailing: audienceLabel),
          const UiGap(h: 12),
          UiCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const UiTitle("SYSTEM NOTIFICATION", size: 22),
                const UiGap(h: 6),
                Text(
                  "Push a direct notification to user devices.",
                  style: Ui.body(size: 12.5, color: Ui.muted),
                ),
                const UiGap(h: 18),
                const UiEyebrow("TARGET AUDIENCE", color: Ui.muted),
                const UiGap(h: 8),
                Row(
                  children: [
                    Expanded(child: _buildTargetChip("ALL")),
                    const UiGap(w: 8),
                    Expanded(child: _buildTargetChip("PLAYERS")),
                    const UiGap(w: 8),
                    Expanded(child: _buildTargetChip("OWNERS")),
                  ],
                ),
                const UiGap(h: 18),
                const UiEyebrow("TRANSMISSION TITLE", color: Ui.muted),
                const UiGap(h: 8),
                UiField(
                  controller: _broadcastTitleController,
                  hint: "e.g., SERVER MAINTENANCE",
                  icon: Icons.campaign_outlined,
                  textCapitalization: TextCapitalization.characters,
                ),
                const UiGap(h: 14),
                const UiEyebrow("MESSAGE PAYLOAD", color: Ui.muted),
                const UiGap(h: 8),
                UiField(
                  controller: _broadcastMsgController,
                  hint: "Type your announcement here...",
                  maxLines: 4,
                ),
                const UiGap(h: 18),
                UiButton(
                  buttonLabel,
                  height: 46,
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

  Widget _buildTargetChip(String label) {
    return UiChip(
      label,
      selected: _broadcastTarget == label,
      height: 36,
      onTap: () => setState(() => _broadcastTarget = label),
    );
  }

  // ==========================================
  // TAB 3: THE TRIBUNAL UI
  // ==========================================
  Widget _buildTribunal() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Ui.pagePad, 8, Ui.pagePad, 12),
          child: UiField(
            hint: "SEARCH USERS BY EMAIL...",
            icon: Icons.search,
            onChanged: (val) => setState(() => _userSearchQuery = val.toLowerCase()),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: _allUsersStream,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    "SYSTEM OFFLINE.",
                    style: Ui.body(size: 13, color: Ui.red, weight: FontWeight.w800),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: Ui.volt, strokeWidth: 3),
                );
              }

              final allUsers = snapshot.data ?? [];
              final filteredUsers = allUsers.where((data) {
                final email = (data['email'] ?? '').toString().toLowerCase();
                return email.contains(_userSearchQuery);
              }).toList();

              if (filteredUsers.isEmpty) {
                return Center(
                  child: Text(
                    "NO PERSONNEL FOUND.",
                    style: Ui.display(size: 20, color: Ui.muted),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(Ui.pagePad, 0, Ui.pagePad, 20),
                itemCount: filteredUsers.length,
                separatorBuilder: (_, _) => const UiGap(h: 10),
                itemBuilder: (context, index) {
                  final data = filteredUsers[index];
                  final bool isBanned = data['isBanned'] ?? false;
                  final String rawRole =
                      (data['role'] ?? 'player').toString().toUpperCase();
                  final String email = (data['email'] ?? 'Unknown').toString();
                  final String initial = email.isNotEmpty ? email[0].toUpperCase() : '?';

                  final Color avatarColor = isBanned
                      ? Ui.muted
                      : (rawRole == 'ADMIN' || rawRole == 'STAFF')
                          ? Ui.volt
                          : rawRole == 'FIELD_OWNER'
                              ? Ui.heatTint
                              : Ui.squadBlueTint;

                  return UiPanel(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        UiAvatar(initial, color: avatarColor, size: 38),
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
                                  size: 13.5,
                                  color: isBanned ? Ui.muted : Ui.ink,
                                  weight: FontWeight.w700,
                                ).copyWith(
                                  decoration:
                                      isBanned ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              const UiGap(h: 6),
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
                          activeThumbColor: Ui.onVolt,
                          activeTrackColor: Ui.volt,
                          inactiveThumbColor: Ui.muted,
                          inactiveTrackColor: Ui.surface2,
                          trackOutlineColor:
                              WidgetStateProperty.all(Ui.hairlineStrong),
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
      const UiTag("PLAYER", tone: UiTagTone.blue),
    ];

    if (role == 'FIELD_OWNER') {
      badges.add(const UiTag("FIELD OWNER", tone: UiTagTone.orange));
    } else if (role == 'STAFF' || role == 'ADMIN') {
      badges.add(UiTag(role, tone: UiTagTone.volt));
    }

    if (isBanned) {
      badges.add(const UiTag("SUSPENDED", tone: UiTagTone.red));
    }

    return badges;
  }
}
