import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import 'employer_jobs_tab.dart';
import 'employer_saved_tab.dart';
import 'employer_settings_tab.dart';
import 'employer_hired_tab.dart';

class EmployerDashboard extends StatelessWidget {
  const EmployerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    if (!appState.hasActiveSubscription) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final currentState = Provider.of<AppState>(context, listen: false);
        if (currentState.currentScreen == 'employerDashboard' &&
            !currentState.hasActiveSubscription) {
          currentState.navigateTo('subscription');
        }
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final selectedTab = appState.selectedEmployerBottomTab;

    final List<Widget> pages = const [
      EmployerHomeTab(),
      EmployerJobsTab(),
      EmployerHiredTab(),
      EmployerSavedTab(),
      EmployerSettingsTab(),
    ];

    return Scaffold(
      extendBody: true,
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: selectedTab,
          children: pages,
        ),
      ),
      bottomNavigationBar: _EmployerBottomBar(
        selectedTab: selectedTab,
        onTabSelected: appState.setEmployerBottomTab,
      ),
    );
  }
}

// ===========================================================================
// EMPLOYER HOME TAB — REAL APPLICATIONS (NO MOCK DATA)
// ===========================================================================
class EmployerHomeTab extends StatefulWidget {
  const EmployerHomeTab({super.key});

  @override
  State<EmployerHomeTab> createState() => _EmployerHomeTabState();
}

class _EmployerHomeTabState extends State<EmployerHomeTab> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _applications = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchApplications();
    // Load unread notification count for the bell badge
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<AppState>(context, listen: false).loadUnreadCount();
      }
    });
  }

  Future<void> _fetchApplications() async {
    final appState = Provider.of<AppState>(context, listen: false);
    setState(() {
      _isLoading = true;
      _error = null;
    });
    await appState.loadEmployerApplications();
    if (mounted) {
      setState(() {
        _applications = appState.employerApplications;
        _isLoading = false;
      });
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour >= 12 && hour < 17) return 'Good Afternoon';
    if (hour >= 17) return 'Good Evening';
    return 'Good Morning';
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  }

  bool _isAccepted(Map<String, dynamic> application) {
    return application['status']?.toString().toLowerCase() == 'accepted';
  }

  bool _isPending(Map<String, dynamic> application) {
    final status = application['status']?.toString().toLowerCase();
    if (status == null || status.isEmpty) return false;
    return status != 'accepted' && status != 'rejected';
  }

  void _openDriverProfileFromApplication(Map<String, dynamic> app) {
    final appState = Provider.of<AppState>(context, listen: false);
    final initials = _getInitials(app['employee_name'] ?? 'Unknown');
    final status = app['status'] ?? 'submitted';
    final badgeColor = _statusColor(status);

    appState.setSelectedApplicationId(app['id']?.toString());
    appState.setSelectedDriver({
      'name': app['employee_name'] ?? 'Unknown',
      'role': app['job_title'] ?? 'Job',
      'license_class': 'N/A',
      'experience': 'N/A',
      'location': app['job_location'] ?? 'N/A',
      'initials': initials,
      'color': badgeColor.toARGB32(),
      'phone': app['employee_phone'] ?? '+255712345678',
      'email': app['employee_email'] ?? 'unknown@email.com',
      'employee_id': app['employee_id'],
      'application_id': app['id'],
      'status': status,
    }, fromApplication: true);
    appState.navigateTo('driverProfile');
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'accepted') return Colors.green;
    if (s == 'submitted' || s == 'new') return AppColors.primary;
    if (s == 'under_review' || s == 'in review') return AppColors.orange;
    if (s == 'rejected') return AppColors.danger;
    return AppColors.muted;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final companyName = appState.empCompanyName.isNotEmpty
        ? appState.empCompanyName
        : 'Employer';

    final acceptedDrivers = _applications
        .where(_isAccepted)
        .take(2)
        .toList();
    final pendingDrivers = _applications
        .where(_isPending)
        .take(2)
        .toList();

    return RefreshIndicator(
      onRefresh: _fetchApplications,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greeting()},',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        companyName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => appState.navigateTo('notifications'),
                    child: Stack(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Icon(
                            Icons.notifications_none_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        if (appState.unreadNotificationsCount > 0)
                          Positioned(
                            right: 8,
                            top: 8,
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
                  ),
                ],
              ),
            ),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Column(
                    children: [
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _fetchApplications,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 18),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: const Icon(
                                Icons.people_alt_rounded,
                                color: AppColors.primary,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Text(
                              'Total Hired',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${_applications.where(_isAccepted).length}',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Active Guards',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.text,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => appState.navigateTo('employerAcceptedDrivers'),
                          child: const Text(
                            'See all →',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (acceptedDrivers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Center(
                        child: Text(
                          'No accepted guards yet.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    ...acceptedDrivers.map((app) => Padding(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
                          child: _DriverCard(
                            data: app,
                            onViewProfile: () => _openDriverProfileFromApplication(app),
                          ),
                        )),
                  const SizedBox(height: 18),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: const Text(
                      'Guard Requests',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (pendingDrivers.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Center(
                        child: Text(
                          'No pending guard requests.',
                          style: TextStyle(color: AppColors.muted),
                        ),
                      ),
                    )
                  else
                    ...pendingDrivers.map((app) => Padding(
                          padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
                          child: _RequestCard(
                            data: app,
                            onViewProfile: () => _openDriverProfileFromApplication(app),
                          ),
                        )),
                  const SizedBox(height: 20),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Request card (used on home tab)
// ---------------------------------------------------------------------------
class _DriverCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onViewProfile;

  const _DriverCard({required this.data, required this.onViewProfile});

  @override
  Widget build(BuildContext context) {
    final status = data['status']?.toString() ?? 'accepted';
    final color = _statusColor(status); 

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  (data['initials'] ?? 'U').toString(),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['employee_name'] ?? 'Unknown',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data['job_title'] ?? 'Job',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Accepted',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 12,
                color: AppColors.faint,
              ),
              const SizedBox(width: 2),
              Text(
                data['job_location'] ?? 'N/A',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.faint,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.email_outlined,
                size: 12,
                color: AppColors.faint,
              ),
              const SizedBox(width: 2),
              Text(
                data['employee_email'] ?? 'N/A',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.faint,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onViewProfile,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text(
                'View Profile',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'accepted') return Colors.green;
    if (s == 'submitted' || s == 'new') return AppColors.primary;
    if (s == 'under_review' || s == 'in review') return AppColors.orange;
    if (s == 'rejected') return AppColors.danger;
    return AppColors.muted;
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onViewProfile;

  const _RequestCard({required this.data, required this.onViewProfile});

  @override
  Widget build(BuildContext context) {
    final status = data['status']?.toString() ?? 'submitted';
    final badgeColor = _statusColor(status);
    final bgColor = badgeColor;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.schedule_rounded, size: 11, color: badgeColor),
                const SizedBox(width: 4),
                Text(
                  _statusDisplay(status),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: bgColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  (data['initials'] ?? 'U').toString(),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: bgColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['employee_name'] ?? data['name'] ?? 'Unknown',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data['job_title'] ?? 'Job',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 12, color: AppColors.faint),
                        const SizedBox(width: 2),
                        Text(
                          data['job_location'] ?? data['location'] ?? 'N/A',
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.faint,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: onViewProfile,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              child: const Text(
                'View Profile',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _statusDisplay(String status) {
    switch (status.toLowerCase()) {
      case 'submitted': return 'Pending';
      case 'under_review': return 'Under Review';
      case 'accepted': return 'Accepted';
      case 'rejected': return 'Rejected';
      default: return 'Pending';
    }
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'submitted' || s == 'new') return AppColors.primary;
    if (s == 'under_review' || s == 'in review') return AppColors.orange;
    if (s == 'accepted') return Colors.green;
    if (s == 'rejected') return AppColors.danger;
    return AppColors.muted;
  }
}

// ===========================================================================
// CUSTOM BOTTOM BAR
// ===========================================================================
class _EmployerBottomBar extends StatelessWidget {
  final int selectedTab;
  final void Function(int) onTabSelected;

  const _EmployerBottomBar({
    required this.selectedTab,
    required this.onTabSelected,
  });

  static const double _barHeight = 70.0;
  static const double _fabDiameter = 60.0;
  static const double _fabOverlap = 22.0;
  static const double _hMargin = 16.0;
  static const double _bMargin = 18.0;

  @override
  Widget build(BuildContext context) {
    final double totalHeight = _barHeight + _fabOverlap + _bMargin;

    return SizedBox(
      height: totalHeight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _hMargin),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.bottomCenter,
          children: [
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
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _NavItem(
                            index: 1,
                            selectedIndex: selectedTab,
                            outlineIcon: Icons.work_outline_rounded,
                            solidIcon: Icons.work_rounded,
                            label: 'Jobs',
                            onTap: onTabSelected,
                          ),
                          _NavItem(
                            index: 2,
                            selectedIndex: selectedTab,
                            outlineIcon: Icons.assignment_outlined,
                            solidIcon: Icons.assignment_rounded,
                            label: 'Requests',
                            onTap: onTabSelected,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: _fabDiameter + 8),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _NavItem(
                            index: 3,
                            selectedIndex: selectedTab,
                            outlineIcon: Icons.favorite_outline_rounded,
                            solidIcon: Icons.favorite_rounded,
                            label: 'Saved',
                            onTap: onTabSelected,
                          ),
                          _NavItem(
                            index: 4,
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
                      colors: [
                        Colors.lightBlue.shade300,
                        Colors.blue.shade700,
                      ],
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
                    selectedTab == 0
                        ? Icons.home_rounded
                        : Icons.home_outlined,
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
