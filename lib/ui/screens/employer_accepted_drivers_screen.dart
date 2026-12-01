import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class EmployerAcceptedDriversScreen extends StatefulWidget {
  const EmployerAcceptedDriversScreen({super.key});

  @override
  State<EmployerAcceptedDriversScreen> createState() =>
      _EmployerAcceptedDriversScreenState();
}

class _EmployerAcceptedDriversScreenState
    extends State<EmployerAcceptedDriversScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _drivers = [];

  @override
  void initState() {
    super.initState();
    _loadDrivers();
  }

  Future<void> _loadDrivers() async {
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

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'accepted') return Colors.green;
    if (s == 'submitted' || s == 'new') return AppColors.primary;
    if (s == 'under_review' || s == 'in review') return AppColors.orange;
    if (s == 'rejected') return AppColors.danger;
    return AppColors.muted;
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () {
            if (appState.screenStack.isNotEmpty) {
              appState.goBack();
            } else {
              appState.navigateTo('employerDashboard');
            }
          },
        ),
        title: const Text(
          'Accepted Guards',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
      ),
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
                        onPressed: _loadDrivers,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : _drivers.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No accepted guards yet.',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadDrivers,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                        itemCount: _drivers.length,
                        itemBuilder: (context, index) {
                          final driver = _drivers[index];
                          final initials = _getInitials(driver['employee_name'] ?? 'Unknown');
                          final status = driver['status'] ?? 'accepted';
                          final color = _statusColor(status);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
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
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: color.withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        initials,
                                        style: TextStyle(
                                          fontSize: 16,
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
                                            driver['employee_name'] ?? 'Unknown',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            driver['job_title'] ?? 'Job',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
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
                                      driver['job_location'] ?? 'N/A',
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
                                      driver['employee_email'] ?? 'N/A',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.faint,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _openProfile(driver),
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
                              ],
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
