import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class EmployerHiredTab extends StatefulWidget {
  const EmployerHiredTab({super.key});

  @override
  State<EmployerHiredTab> createState() => _EmployerHiredTabState();
}

class _EmployerHiredTabState extends State<EmployerHiredTab> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _drivers = [];

  @override
  void initState() {
    super.initState();
    _loadAcceptedDrivers();
  }

  Future<void> _loadAcceptedDrivers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await ApiService.getEmployerApplications(status: 'accepted');

    if (!mounted) return;

    if (result['success']) {
      setState(() {
        _drivers = List<Map<String, dynamic>>.from(result['applications'] ?? []);
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = result['message'] ?? 'Failed to load accepted guards';
        _isLoading = false;
      });
    }
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'accepted') return Colors.green;
    if (s == 'submitted' || s == 'new') return AppColors.primary;
    if (s == 'under_review' || s == 'in review') return AppColors.orange;
    if (s == 'rejected') return AppColors.danger;
    return AppColors.muted;
  }

  void _openProfile(Map<String, dynamic> driver) {
    final appState = Provider.of<AppState>(context, listen: false);
    final initials = _getInitials(driver['employee_name'] ?? 'Unknown');
    final color = _statusColor(driver['status'] ?? 'accepted');

    appState.setSelectedApplicationId(driver['id']?.toString());
    appState.setSelectedDriver({
      'name': driver['employee_name'] ?? 'Unknown',
      'role': driver['job_title'] ?? 'Job',
      'license_class': 'N/A',
      'experience': 'N/A',
      'location': driver['job_location'] ?? 'N/A',
      'initials': initials,
      'color': color.toARGB32(),
      'phone': driver['employee_phone'] ?? '+255712345678',
      'email': driver['employee_email'] ?? 'unknown@email.com',
      'employee_id': driver['employee_id'],
      'application_id': driver['id'],
      'status': driver['status'] ?? 'accepted',
    }, fromApplication: true);
    appState.navigateTo('driverProfile');
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final drivers = _drivers.take(4).toList();
    final total = _drivers.length;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadAcceptedDrivers,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                            'Hired Guards',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                            'Accepted guards currently on your team',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => appState.navigateTo('notifications'),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.recruitBlue,
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Stack(
                                    children: [
                                      const Positioned.fill(
                                        child: Icon(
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
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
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
                                  '$total',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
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
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: drivers.isEmpty
                          ? const Center(
                              child: Text(
                                'No accepted guards yet.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppColors.muted,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(18, 0, 18, 104),
                              itemCount: drivers.length,
                              itemBuilder: (context, i) {
                                final d = drivers[i];
                                final initials = _getInitials(d['employee_name'] ?? 'Unknown');
                                final status = d['status'] ?? 'accepted';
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
                                              initials,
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
                                                  d['employee_name'] ?? 'Unknown',
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: AppColors.text,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  d['job_title'] ?? 'Job',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: AppColors.muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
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
                                            d['job_location'] ?? 'N/A',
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
                                            d['employee_email'] ?? 'N/A',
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
                                          onPressed: () => _openProfile(d),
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
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}

