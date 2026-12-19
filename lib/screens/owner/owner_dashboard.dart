import 'package:flutter/material.dart';

import '../../data/field_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/ui.dart';
import '../../widgets/ui.dart';
import '../login_screen.dart';
import '../player/player_home_screen.dart';
import 'add_field_screen.dart';
import 'manage_games_screen.dart';
import 'owner_stats_screen.dart';

class OwnerDashboard extends StatefulWidget {
  final JomBolaUser user;

  const OwnerDashboard({super.key, required this.user});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  int _streamKey = 0;

  JomBolaUser get user => widget.user;

  void _openAddField(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddFieldScreen(user: user)),
    );
  }

  void _openStats(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OwnerStatsScreen(user: user)),
    );
  }

  void _openPlayerFeed(BuildContext context) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => PlayerHomeScreen(user: user)),
    );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Coming soon.'),
        backgroundColor: Ui.surface2,
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Ui.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(Ui.rCard)),
        side: BorderSide(color: Ui.hairline),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const UiLogoMark(size: 32),
                  const UiGap(h: 14),
                  const UiEyebrow('Owner account'),
                  const UiGap(h: 4),
                  UiTitle(user.businessName ?? 'Owner HQ', size: 19),
                  const UiGap(h: 2),
                  Text(
                    user.email,
                    style: Ui.body(size: 12, color: Ui.muted),
                  ),
                ],
              ),
            ),
            const Divider(color: Ui.hairline, height: 1),
            const UiGap(h: 8),
            _buildDrawerItem(
              icon: Icons.sports_soccer_outlined,
              title: 'Player feed',
              onTap: () {
                Navigator.pop(context);
                _openPlayerFeed(context);
              },
            ),
            _buildDrawerItem(
              icon: Icons.bar_chart_rounded,
              title: 'Arena analytics',
              onTap: () {
                Navigator.pop(context);
                _openStats(context);
              },
            ),
            _buildDrawerItem(
              icon: Icons.settings_outlined,
              title: 'Settings',
              onTap: () {
                Navigator.pop(context);
                _showComingSoon(context);
              },
            ),
            const Spacer(),
            const Divider(color: Ui.hairline, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: UiButton(
                'Log out',
                variant: UiButtonVariant.ghost,
                height: 44,
                onTap: () async {
                  await AuthService.signOut();
                  if (context.mounted) {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Icon(icon, color: Ui.muted, size: 20),
      title: Text(
        title,
        style: Ui.body(size: 14, color: Ui.ink, weight: FontWeight.w500),
      ),
      onTap: onTap,
    );
  }

  Widget _buildKpiPanel({
    required String label,
    required String value,
    required String foot,
  }) {
    return UiPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Ui.body(size: 11, color: Ui.muted, weight: FontWeight.w500),
          ),
          const UiGap(h: 6),
          UiNumber(value, size: 20),
          const UiGap(h: 4),
          Text(
            foot,
            style: Ui.body(size: 11, color: Ui.dim),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool showDivider = true,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: showDivider
              ? const Border(bottom: BorderSide(color: Ui.hairline))
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, size: 19, color: Ui.muted),
            const UiGap(w: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Ui.body(
                      size: 14,
                      color: Ui.ink,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const UiGap(h: 2),
                  Text(
                    subtitle,
                    style: Ui.body(size: 12, color: Ui.muted),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: Ui.dim,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Expanded(
              child: UiPanel(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiSkeleton(width: 56, height: 10),
                    UiGap(h: 8),
                    UiSkeleton(width: 36, height: 22),
                    UiGap(h: 6),
                    UiSkeleton(width: 96, height: 10),
                  ],
                ),
              ),
            ),
            UiGap(w: 10),
            Expanded(
              child: UiPanel(
                padding: EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiSkeleton(width: 64, height: 10),
                    UiGap(h: 8),
                    UiSkeleton(width: 36, height: 22),
                    UiGap(h: 6),
                    UiSkeleton(width: 84, height: 10),
                  ],
                ),
              ),
            ),
          ],
        ),
        const UiGap(h: 20),
        Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Ui.hairline)),
          ),
          child: Column(
            children: List.generate(
              3,
              (_) => Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Ui.hairline)),
                ),
                child: const Row(
                  children: [
                    UiSkeleton(width: 36, height: 36, radius: 8),
                    UiGap(w: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiSkeleton(width: 140, height: 12),
                          UiGap(h: 6),
                          UiSkeleton(width: 96, height: 10),
                        ],
                      ),
                    ),
                    UiGap(w: 12),
                    UiSkeleton(width: 54, height: 22, radius: 6),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const UiEyebrow('Quick actions'),
        const UiGap(h: 8),
        Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: Ui.hairline),
              bottom: BorderSide(color: Ui.hairline),
            ),
          ),
          child: Column(
            children: [
              _buildActionRow(
                icon: Icons.add_box_outlined,
                title: 'Add arena',
                subtitle: 'Register a new venue',
                onTap: () => _openAddField(context),
              ),
              _buildActionRow(
                icon: Icons.bar_chart_rounded,
                title: 'Arena stats',
                subtitle: 'Revenue and fill rate',
                onTap: () => _openStats(context),
              ),
              _buildActionRow(
                icon: Icons.sports_soccer_outlined,
                title: 'Player feed',
                subtitle: 'Browse open games',
                onTap: () => _openPlayerFeed(context),
              ),
              _buildActionRow(
                icon: Icons.settings_outlined,
                title: 'Owner settings',
                subtitle: 'Coming soon',
                showDivider: false,
                onTap: () => _showComingSoon(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final businessLabel = user.businessName ?? 'Owner account';

    return Scaffold(
      backgroundColor: Ui.canvas,
      drawer: _buildDrawer(context),
      body: UiBackground(
        child: SafeArea(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            key: ValueKey(_streamKey),
            stream: FieldRepository.watchFieldsByOwner(user.uid),
            builder: (context, snapshot) {
              final docs = snapshot.data ?? [];
              final approvedCount =
                  docs.where((d) => d['isApproved'] == true).length;
              final pendingCount = docs.length - approvedCount;
              final hasApproved = approvedCount > 0;
              final firstApprovedIndex =
                  docs.indexWhere((d) => d['isApproved'] == true);
              final headerTitle = docs.length == 1
                  ? (docs.first['fieldName'] ?? 'Owner HQ').toString()
                  : 'Owner HQ';

              return Column(
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Ui.pagePad,
                      12,
                      Ui.pagePad,
                      14,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Builder(
                          builder: (ctx) => UiIconButton(
                            Icons.menu,
                            onTap: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                        const UiGap(w: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              UiEyebrow(businessLabel),
                              const UiGap(h: 2),
                              UiTitle(headerTitle, size: 24),
                            ],
                          ),
                        ),
                        if (docs.isNotEmpty) ...[
                          const UiGap(w: 8),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: UiTag(
                              hasApproved ? 'Approved' : 'Pending',
                              tone: hasApproved
                                  ? UiTagTone.volt
                                  : UiTagTone.orange,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(
                        Ui.pagePad,
                        0,
                        Ui.pagePad,
                        20,
                      ),
                      children: [
                        if (snapshot.hasError) ...[
                          UiErrorBanner(
                            message: "Couldn't load arenas",
                            detail: 'Check your connection and try again.',
                            onRetry: () => setState(() => _streamKey++),
                          ),
                          const UiGap(h: 24),
                          _buildActionsSection(context),
                        ] else if (!snapshot.hasData) ...[
                          _buildLoadingState(),
                        ] else if (docs.isEmpty) ...[
                          UiEmptyState(
                            title: 'No arena linked yet',
                            message:
                                'Add your venue to start publishing matches and taking bookings.',
                            actionLabel: 'Add arena',
                            onAction: () => _openAddField(context),
                          ),
                          const UiGap(h: 24),
                          _buildActionsSection(context),
                        ] else ...[
                          // 2-column flat KPI band (from live field stream)
                          Row(
                            children: [
                              Expanded(
                                child: _buildKpiPanel(
                                  label: 'Arenas',
                                  value: '${docs.length}',
                                  foot:
                                      '$approvedCount live · $pendingCount pending',
                                ),
                              ),
                              const UiGap(w: 10),
                              Expanded(
                                child: _buildKpiPanel(
                                  label: 'Live fields',
                                  value: '$approvedCount',
                                  foot: hasApproved
                                      ? 'Ready to host'
                                      : 'Awaiting HQ',
                                ),
                              ),
                            ],
                          ),

                          const UiGap(h: 24),
                          _buildActionsSection(context),

                          const UiGap(h: 24),
                          UiSectionHeader(
                            'Your arenas',
                            trailing: '${docs.length} total',
                          ),
                          const UiGap(h: 10),

                          ...List.generate(docs.length, (index) {
                            final data = docs[index];
                            final bool isApproved = data['isApproved'] ?? false;
                            final String docId = data['id'].toString();
                            final String fieldName =
                                (data['fieldName'] ?? 'Unknown arena')
                                    .toString();
                            final String displayLocation = (data['location'] ??
                                    data['city'] ??
                                    data['address'] ??
                                    data['area'] ??
                                    'Location TBA')
                                .toString();
                            final bool isPrimaryAction =
                                isApproved && index == firstApprovedIndex;

                            void handleTap() {
                              if (isApproved) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ManageGamesScreen(
                                      user: user,
                                      fieldId: docId,
                                      fieldName: fieldName,
                                    ),
                                  ),
                                );
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Arena pending approval.'),
                                    backgroundColor: Ui.surface2,
                                  ),
                                );
                              }
                            }

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: UiCard(
                                onTap: handleTap,
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: UiTitle(fieldName, size: 17),
                                        ),
                                        const UiGap(w: 8),
                                        UiTag(
                                          isApproved ? 'Live' : 'Pending',
                                          tone: isApproved
                                              ? UiTagTone.volt
                                              : UiTagTone.orange,
                                        ),
                                      ],
                                    ),
                                    const UiGap(h: 4),
                                    Text(
                                      displayLocation,
                                      style: Ui.body(size: 12, color: Ui.muted),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const UiGap(h: 12),
                                    UiButton(
                                      isApproved
                                          ? 'Manage games'
                                          : 'Awaiting approval',
                                      variant: isPrimaryAction
                                          ? UiButtonVariant.primary
                                          : isApproved
                                              ? UiButtonVariant.ghost
                                              : UiButtonVariant.dark,
                                      height: 40,
                                      onTap: handleTap,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),

                  UiDock(
                    currentIndex: 0,
                    items: [
                      const UiDockItem(Icons.bolt, 'Home'),
                      UiDockItem(
                        Icons.add_box_outlined,
                        'New',
                        onTap: () => _openAddField(context),
                      ),
                      UiDockItem(
                        Icons.bar_chart_rounded,
                        'Stats',
                        onTap: () => _openStats(context),
                      ),
                      UiDockItem(
                        Icons.sports_soccer_outlined,
                        'Feed',
                        onTap: () => _openPlayerFeed(context),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
