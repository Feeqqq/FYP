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

class OwnerDashboard extends StatelessWidget {
  final JomBolaUser user;

  const OwnerDashboard({super.key, required this.user});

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
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Ui.volt,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.business_center_outlined,
                      size: 24,
                      color: Ui.onVolt,
                    ),
                  ),
                  const UiGap(h: 16),
                  const UiEyebrow('OWNER ACCOUNT'),
                  const UiGap(h: 6),
                  UiTitle(
                    user.businessName ?? "HQ",
                    size: 26,
                  ),
                  const UiGap(h: 4),
                  Text(
                    user.email,
                    style: Ui.body(size: 12, color: Ui.muted),
                  ),
                ],
              ),
            ),
            const Divider(color: Ui.hairline, height: 1),
            const UiGap(h: 12),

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
                    backgroundColor: Ui.surface2,
                  ),
                );
              },
            ),

            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(20),
              child: UiButton(
                'LOGOUT',
                variant: UiButtonVariant.ghost,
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
          color: Ui.surface2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Ui.hairline),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: Ui.ink, size: 19),
      ),
      title: Text(
        title,
        style: Ui.display(size: 19, color: Ui.ink),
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
    final bg = primary ? Ui.volt : Ui.surface;
    final border = primary ? Ui.volt : Ui.hairline;
    final fg = primary ? Ui.onVolt : Ui.ink;
    final subColor = primary ? Ui.onVolt.withValues(alpha: 0.6) : Ui.muted;
    final iconBg = primary ? Ui.onVolt.withValues(alpha: 0.12) : Ui.surface2;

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
              const UiGap(h: 18),
              Text(
                title.toUpperCase(),
                style: Ui.display(size: 19, color: fg, height: 0.95),
              ),
              const UiGap(h: 4),
              Text(
                subtitle.toUpperCase(),
                style: Ui.body(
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
        border: Border.all(color: hot ? Colors.transparent : Ui.hairline),
        gradient: hot
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Ui.volt, Ui.voltDark],
              )
            : null,
        color: hot ? null : Ui.surface,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: Ui.body(
              size: 9,
              color: hot ? Ui.onVolt.withValues(alpha: 0.6) : Ui.muted,
              weight: FontWeight.w800,
              letterSpacing: 1.8,
            ),
          ),
          const UiGap(h: 10),
          UiNumber(
            value,
            size: 38,
            color: hot ? Ui.onVolt : Ui.ink,
          ),
          const UiGap(h: 6),
          Text(
            foot.toUpperCase(),
            style: Ui.body(
              size: 9,
              color: hot ? Ui.onVolt.withValues(alpha: 0.6) : Ui.muted,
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
      backgroundColor: Ui.canvas,
      drawer: _buildDrawer(context),
      body: UiBackground(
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
                padding: const EdgeInsets.symmetric(horizontal: Ui.pagePad),
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.only(top: 12, bottom: 14),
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
                                UiEyebrow('OWNER · $businessLabel'),
                                const UiGap(h: 4),
                                const UiTitle('OWNER HQ.', size: 34),
                              ],
                            ),
                          ),
                          if (docs.isNotEmpty) ...[
                            const UiGap(w: 8),
                            UiTag(
                              hasApproved ? 'APPROVED' : 'PENDING',
                              tone: hasApproved
                                  ? UiTagTone.volt
                                  : UiTagTone.orange,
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
                              const UiGap(w: 12),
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

                          const UiGap(h: 14),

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
                              const UiGap(w: 12),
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
                          const UiGap(h: 12),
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
                              const UiGap(w: 12),
                              Expanded(
                                child: _buildActionTile(
                                  icon: Icons.settings_outlined,
                                  title: 'OWNER\nSETTINGS',
                                  subtitle: 'Coming soon',
                                  onTap: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("COMING SOON."),
                                        backgroundColor: Ui.surface2,
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),

                          const UiGap(h: 22),
                          UiSectionHeader(
                            'YOUR EMPIRE',
                            trailing: '${docs.length} TOTAL',
                          ),
                          const UiGap(h: 12),

                          if (snapshot.hasError)
                            UiPanel(
                              child: Text(
                                "ERROR:\n${snapshot.error}",
                                style: Ui.body(
                                  size: 13,
                                  color: Ui.red,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            )
                          else if (!snapshot.hasData)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 36),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: Ui.volt,
                                ),
                              ),
                            )
                          else if (docs.isEmpty)
                            UiPanel(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 32,
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.stadium_outlined,
                                    size: 38,
                                    color: Ui.muted,
                                  ),
                                  const UiGap(h: 12),
                                  const UiTitle(
                                    'NO ARENAS YET.',
                                    size: 22,
                                    color: Ui.muted,
                                  ),
                                  const UiGap(h: 6),
                                  Text(
                                    'Tap + NEW FIELD to register your first venue.',
                                    textAlign: TextAlign.center,
                                    style: Ui.body(
                                      size: 12,
                                      color: Ui.muted,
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
                                      backgroundColor: Ui.surface2,
                                    ),
                                  );
                                }
                              }

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 13),
                                child: UiCard(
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
                                            child: UiTitle(
                                              fieldName,
                                              size: 25,
                                            ),
                                          ),
                                          const UiGap(w: 10),
                                          UiTag(
                                            isApproved ? 'LIVE' : 'PENDING',
                                            tone: isApproved
                                                ? UiTagTone.volt
                                                : UiTagTone.orange,
                                          ),
                                        ],
                                      ),
                                      const UiGap(h: 8),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            size: 14,
                                            color: Ui.muted,
                                          ),
                                          const UiGap(w: 5),
                                          Expanded(
                                            child: Text(
                                              displayLocation.toUpperCase(),
                                              style: Ui.body(
                                                size: 11,
                                                color: Ui.muted,
                                                weight: FontWeight.w700,
                                                letterSpacing: 0.7,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const UiGap(h: 16),
                                      UiButton(
                                        isApproved
                                            ? 'TAP TO MANAGE GAMES'
                                            : 'AWAITING ADMIN APPROVAL',
                                        variant: isApproved
                                            ? UiButtonVariant.primary
                                            : UiButtonVariant.dark,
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
                    UiDock(
                      currentIndex: 0,
                      items: [
                        const UiDockItem(Icons.bolt, 'Home'),
                        UiDockItem(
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
                        UiDockItem(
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
                        UiDockItem(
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
