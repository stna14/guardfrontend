import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import 'home_tab.dart';
import 'applications_tab.dart';
import 'settings_tab.dart';
import 'saved_jobs_screen.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final selectedTab = appState.selectedBottomTab;

    final List<Widget> pages = const [
      HomeTab(),
      ApplicationsTab(),
      SavedJobsScreen(),
      SettingsTab(),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(index: selectedTab, children: pages),
      ),
      bottomNavigationBar: _CustomBottomBar(
        selectedTab: selectedTab,
        unreadNotifications: appState.unreadNotificationsCount,
        hasActiveSubscription: appState.hasActiveSubscription,
        onTabSelected: (index) {
          if (index == 0 && !appState.hasActiveSubscription) {
            appState.navigateTo('subscription');
            return;
          }
          appState.setBottomTab(index);
        },
        onNotificationsTap: () => appState.navigateTo('notifications'),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Custom bottom bar — Stack-based, full control
// ---------------------------------------------------------------------------
class _CustomBottomBar extends StatelessWidget {
  final int selectedTab;
  final int unreadNotifications;
  final bool hasActiveSubscription;
  final void Function(int) onTabSelected;
  final VoidCallback onNotificationsTap;

  const _CustomBottomBar({
    required this.selectedTab,
    required this.unreadNotifications,
    required this.hasActiveSubscription,
    required this.onTabSelected,
    required this.onNotificationsTap,
  });

  static const double _barHeight = 70.0;
  static const double _fabDiameter = 60.0;
  static const double _fabOverlap = 22.0; // how far FAB pokes above bar top
  static const double _hMargin = 16.0;
  static const double _bMargin = 18.0;

  @override
  Widget build(BuildContext context) {
    // Total widget height = bar + how much FAB rises above it
    final double totalHeight = _barHeight + _fabOverlap + _bMargin;

    return SizedBox(
      height: totalHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _hMargin),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
            // ── Rounded gradient bar ───────────────────────────────
            Positioned(
              bottom: _bMargin,
              left: 0,
              right: 0,
              height: _barHeight,
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.white, Color(0xFFE8F4FF)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(36),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blueAccent.withValues(alpha: 0.18),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Left 2 tabs
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _NavItem(
                            index: 1,
                            selectedIndex: selectedTab,
                            outlineIcon: Icons.work_outline_rounded,
                            solidIcon: Icons.work_rounded,
                            label: 'Apps',
                            onTap: onTabSelected,
                          ),
                          _NavItem(
                            index: 2,
                            selectedIndex: selectedTab,
                            outlineIcon: Icons.favorite_outline_rounded,
                            solidIcon: Icons.favorite_rounded,
                            label: 'Saved',
                            onTap: onTabSelected,
                          ),
                        ],
                      ),
                    ),
                    // Gap for FAB
                    const SizedBox(width: _fabDiameter + 8),
                    // Right 2 tabs
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _NotificationNavItem(
                            unreadCount: unreadNotifications,
                            onTap: onNotificationsTap,
                          ),
                          _NavItem(
                            index: 3,
                            selectedIndex: selectedTab,
                            outlineIcon: Icons.settings_outlined,
                            solidIcon: Icons.settings_rounded,
                            label: 'Settings',
                            onTap: onTabSelected,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Home FAB — sits centred, vertically straddling bar top ──
            Positioned(
              bottom: _bMargin + (_barHeight / 2) - (_fabDiameter / 2),
              child: GestureDetector(
                onTap: () => onTabSelected(0),
                child: Container(
                  width: _fabDiameter,
                  height: _fabDiameter,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.lightBlue.shade300, Colors.blue.shade700],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withValues(alpha: 0.4),
                        blurRadius: 14,
                        spreadRadius: 1,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(
                    !hasActiveSubscription
                        ? Icons.lock_rounded
                        : (selectedTab == 0 ? Icons.home_rounded : Icons.home_outlined),
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Single nav item
// ---------------------------------------------------------------------------
class _NavItem extends StatelessWidget {
  final int index;
  final int selectedIndex;
  final IconData outlineIcon;
  final IconData solidIcon;
  final String label;
  final void Function(int) onTap;

  const _NavItem({
    required this.index,
    required this.selectedIndex,
    required this.outlineIcon,
    required this.solidIcon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isSelected = selectedIndex == index;
    return GestureDetector(
      onTap: () => onTap(index),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isSelected ? solidIcon : outlineIcon,
                key: ValueKey(isSelected),
                color: isSelected ? AppColors.primary : AppColors.faint,
                size: 24,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.faint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationNavItem extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onTap;

  const _NotificationNavItem({required this.unreadCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.faint,
                  size: 24,
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.orange,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              'Alerts',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.faint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
