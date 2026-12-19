import 'package:flutter/material.dart';

import '../../data/field_repository.dart';
import '../../models/user_model.dart';
import '../../services/authentication_service.dart';
import '../../theme/volt.dart';
import '../../widgets/volt.dart';
import '../login_screen.dart';
import '../player/player_home_screen.dart';
import 'add_field_screen.dart';
import 'manage_games_screen.dart';
import 'owner_stats_screen.dart';

class OwnerDashboard extends StatelessWidget {
  final JomBolaUser user;

  const OwnerDashboard({super.key, required this.user});

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: Volt.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.horizontal(right: Radius.circular(Volt.rCard)),
        side: BorderSide(color: Volt.hairline),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Volt.volt,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.business_center_outlined,
                      size: 24,
                      color: Volt.onVolt,
                    ),
                  ),
                  const VoltGap(h: 16),
                  const VoltEyebrow('OWNER ACCOUNT'),
                  const VoltGap(h: 6),
                  VoltTitle(
                    user.businessName ?? "HQ",
                    size: 26,
                  ),
                  const VoltGap(h: 4),
                  Text(
                    user.email,
                    style: Volt.body(size: 12, color: Volt.muted),
                  ),
                ],
              ),
            ),
            const Divider(color: Volt.hairline, height: 1),
            const VoltGap(h: 12),

            _buildDrawerItem(
              icon: Icons.sports_soccer_outlined,
              title: "PLAYER FEED",
              onTap: () {
                Navigator.pop(context);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlayerHomeScreen(user: user),
                  ),
                );
              },
            ),
            _buildDrawerItem(
              icon: Icons.bar_chart_rounded,
              title: "ARENA ANALYTICS",
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OwnerStatsScreen(user: user),
                  ),
                );
              },
            ),
            _buildDrawerItem(
              icon: Icons.settings_outlined,
              title: "SETTINGS",
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text("COMING SOON."),
                    backgroundColor: Volt.surface2,
                  ),
                );
              },
            ),

            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(20),
              child: VoltButton(
                'LOGOUT',
                variant: VoltButtonVariant.ghost,
                height: 50,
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 4),
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Volt.surface2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Volt.hairline),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: Volt.ink, size: 19),
      ),
      title: Text(
        title,
        style: Volt.display(size: 19, color: Volt.ink),
      ),
      onTap: onTap,
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool primary = false,
  }) {
    final bg = primary ? Volt.volt : Volt.surface;
    final border = primary ? Volt.volt : Volt.hairline;
    final fg = primary ? Volt.onVolt : Volt.ink;
    final subColor = primary ? Volt.onVolt.withValues(alpha: 0.6) : Volt.muted;
    final iconBg = primary ? Volt.onVolt.withValues(alpha: 0.12) : Volt.surface2;

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 18, color: fg),
              ),
              const VoltGap(h: 18),
              Text(
                title.toUpperCase(),
                style: Volt.display(size: 19, color: fg, height: 0.95),
              ),
              const VoltGap(h: 4),
              Text(
                subtitle.toUpperCase(),
                style: Volt.body(
                  size: 9,
                  color: subColor,
                  weight: FontWeight.w800,
                  letterSpacing: 1.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKpiTile({
    required String label,
    required String value,
    required String foot,
    bool hot = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: hot ? Colors.transparent : Volt.hairline),
        gradient: hot
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Volt.volt, Volt.voltDark],
              )
            : null,
        color: hot ? null : Volt.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: Volt.body(
              size: 9,
              color: hot ? Volt.onVolt.withValues(alpha: 0.6) : Volt.muted,
              weight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),
          const VoltGap(h: 10),
          VoltNumber(
            value,
            size: 38,
            color: hot ? Volt.onVolt : Volt.ink,
          ),
          const VoltGap(h: 6),
          Text(
            foot.toUpperCase(),
            style: Volt.body(
              size: 9,
              color: hot ? Volt.onVolt.withValues(alpha: 0.6) : Volt.muted,
              weight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final businessLabel = (user.businessName ?? "HQ").toUpperCase();

    return Scaffold(
      backgroundColor: Volt.canvas,
      drawer: _buildDrawer(context),
      body: VoltBackground(
        child: SafeArea(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: FieldRepository.watchFieldsByOwner(user.uid),
            builder: (context, snapshot) {
              final docs = snapshot.data ?? [];
              final approvedCount =
                  docs.where((d) => d['isApproved'] == true).length;
              final pendingCount = docs.length - approvedCount;
              final hasApproved = approvedCount > 0;

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: Volt.pagePad),
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Builder(
                            builder: (ctx) => VoltIconButton(
                              Icons.menu,
                              onTap: () => Scaffold.of(ctx).openDrawer(),
                            ),
                          ),
                          const VoltGap(w: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                VoltEyebrow('OWNER · $businessLabel'),
                                const VoltGap(h: 4),
                                const VoltTitle('OWNER HQ.', size: 34),
                              ],
                            ),
                          ),
                          if (docs.isNotEmpty) ...[
                            const VoltGap(w: 8),
                            VoltTag(
                              hasApproved ? 'APPROVED' : 'PENDING',
                              tone: hasApproved
                                  ? VoltTagTone.volt
                                  : VoltTagTone.orange,
                            ),
                          ],
                        ],
                      ),
                    ),

                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.only(bottom: 12),
                        children: [
                          // 2-column KPI band (from live field stream)
                          Row(
                            children: [
                              Expanded(
                                child: _buildKpiTile(
                                  label: 'ARENAS',
                                  value: '${docs.length}',
                                  foot: '$approvedCount LIVE · $pendingCount PENDING',
                                  hot: true,
                                ),
                              ),
                              const VoltGap(w: 12),
                              Expanded(
                                child: _buildKpiTile(
                                  label: 'LIVE FIELDS',
                                  value: '$approvedCount',
                                  foot: hasApproved
                                      ? 'READY TO HOST'
                                      : 'AWAITING HQ',
                                ),
                              ),
                            ],
                          ),

                          const VoltGap(h: 14),

                          // 2x2 Quick Action grid
                          Row(
                            children: [
                              Expanded(
                                child: _buildActionTile(
                                  icon: Icons.add,
                                  title: 'NEW\nFIELD',
                                  subtitle: 'Add arena',
                                  primary: true,
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            AddFieldScreen(user: user),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const VoltGap(w: 12),
                              Expanded(
                                child: _buildActionTile(
                                  icon: Icons.bar_chart_rounded,
                                  title: 'ARENA\nSTATS',
                                  subtitle: 'Analytics',
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            OwnerStatsScreen(user: user),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                          const VoltGap(h: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildActionTile(
                                  icon: Icons.sports_soccer_outlined,
                                  title: 'PLAYER\nFEED',
                                  subtitle: 'Browse games',
                                  onTap: () {
                                    Navigator.pushReplacement(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            PlayerHomeScreen(user: user),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const VoltGap(w: 12),
                              Expanded(
                                child: _buildActionTile(
                                  icon: Icons.settings_outlined,
                                  title: 'OWNER\nSETTINGS',
                                  subtitle: 'Coming soon',
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("COMING SOON."),
                                        backgroundColor: Volt.surface2,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),

                          const VoltGap(h: 22),
                          VoltSectionHeader(
                            'YOUR EMPIRE',
                            trailing: '${docs.length} TOTAL',
                          ),
                          const VoltGap(h: 12),

                          if (snapshot.hasError)
                            VoltPanel(
                              child: Text(
                                "ERROR:\n${snapshot.error}",
                                style: Volt.body(
                                  size: 13,
                                  color: Volt.red,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            )
                          else if (!snapshot.hasData)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 36),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Volt.volt,
                                ),
                              ),
                            )
                          else if (docs.isEmpty)
                            VoltPanel(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 32,
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.stadium_outlined,
                                    size: 38,
                                    color: Volt.muted,
                                  ),
                                  const VoltGap(h: 12),
                                  const VoltTitle(
                                    'NO ARENAS YET.',
                                    size: 22,
                                    color: Volt.muted,
                                  ),
                                  const VoltGap(h: 6),
                                  Text(
                                    'Tap + NEW FIELD to register your first venue.',
                                    textAlign: TextAlign.center,
                                    style: Volt.body(
                                      size: 12,
                                      color: Volt.muted,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...docs.map((data) {
                              final bool isApproved =
                                  data['isApproved'] ?? false;
                              final String docId = data['id'].toString();
                              final String fieldName =
                                  data['fieldName'] ?? "UNKNOWN";
                              final String displayLocation = data['location'] ??
                                  data['city'] ??
                                  data['address'] ??
                                  data['area'] ??
                                  "LOCATION TBA";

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
                                      content: Text(
                                        "ARENA PENDING APPROVAL.",
                                      ),
                                      backgroundColor: Volt.surface2,
                                    ),
                                  );
                                }
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 13),
                                child: VoltCard(
                                  watermark: 'HQ',
                                  onTap: handleTap,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: VoltTitle(
                                              fieldName,
                                              size: 25,
                                            ),
                                          ),
                                          const VoltGap(w: 10),
                                          VoltTag(
                                            isApproved ? 'LIVE' : 'PENDING',
                                            tone: isApproved
                                                ? VoltTagTone.volt
                                                : VoltTagTone.orange,
                                          ),
                                        ],
                                      ),
                                      const VoltGap(h: 8),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 14,
                                            color: Volt.muted,
                                          ),
                                          const VoltGap(w: 5),
                                          Expanded(
                                            child: Text(
                                              displayLocation.toUpperCase(),
                                              style: Volt.body(
                                                size: 11,
                                                color: Volt.muted,
                                                weight: FontWeight.w700,
                                                letterSpacing: 0.7,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const VoltGap(h: 16),
                                      VoltButton(
                                        isApproved
                                            ? 'TAP TO MANAGE GAMES'
                                            : 'AWAITING ADMIN APPROVAL',
                                        variant: isApproved
                                            ? VoltButtonVariant.primary
                                            : VoltButtonVariant.dark,
                                        height: 44,
                                        arrow: isApproved,
                                        onTap: handleTap,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),

                    // Floating pill dock
                    VoltDock(
                      currentIndex: 0,
                      items: [
                        const VoltDockItem(Icons.bolt, 'Home'),
                        VoltDockItem(
                          Icons.add_box_outlined,
                          'New',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddFieldScreen(user: user),
                              ),
                            );
                          },
                        ),
                        VoltDockItem(
                          Icons.bar_chart_rounded,
                          'Stats',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OwnerStatsScreen(user: user),
                              ),
                            );
                          },
                        ),
                        VoltDockItem(
                          Icons.sports_soccer_outlined,
                          'Feed',
                          onTap: () {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PlayerHomeScreen(user: user),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
