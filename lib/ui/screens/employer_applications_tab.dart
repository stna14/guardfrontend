import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class EmployerApplicationsTab extends StatefulWidget {
  const EmployerApplicationsTab({super.key});

  @override
  State<EmployerApplicationsTab> createState() => _EmployerApplicationsTabState();
}

class _EmployerApplicationsTabState extends State<EmployerApplicationsTab>
  with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _applications = [];
  String? _jobTitle;
  int _selectedTab = 0;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final jobId = appState.selectedJobIdForApplications;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    if (jobId == null) {
      setState(() {
        _error = 'No job selected';
        _isLoading = false;
      });
      return;
    }

    final jobDetail = await ApiService.getJobDetail(jobId);
    if (jobDetail['success']) {
      _jobTitle = jobDetail['data']['title'];
    }

    final result = await ApiService.getEmployerApplications(jobId: jobId);
    if (mounted) {
      if (result['success']) {
        setState(() {
          _applications = List<Map<String, dynamic>>.from(result['applications']);
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load applications';
          _isLoading = false;
        });
      }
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

  String _statusDisplay(String status) {
    final s = status.toLowerCase();
    if (s == 'submitted') return 'New';
    if (s == 'under_review') return 'In Review';
    if (s == 'accepted') return 'Accepted';
    if (s == 'rejected') return 'Rejected';
    return status;
  }

  bool _isAccepted(Map<String, dynamic> application) {
    return application['status']?.toString().toLowerCase() == 'accepted';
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
          onPressed: () => appState.goBack(),
        ),
        title: Text(
          _jobTitle ?? 'Applications',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: TabBar(
            controller: _tabController,
            onTap: (index) => setState(() => _selectedTab = index),
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.muted,
            indicatorColor: AppColors.primary,
            tabs: [
              Tab(text: 'Pending (${_applications.where((app) => !_isAccepted(app)).length})'),
              Tab(text: 'Accepted (${_applications.where(_isAccepted).length})'),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
          ),
        ],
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
                        onPressed: _loadData,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
                : (_selectedTab == 0
                      ? _applications.where((app) => !_isAccepted(app)).toList()
                      : _applications.where(_isAccepted).toList())
                    .isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                color: AppColors.recruitBlue,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: const Icon(
                                Icons.assignment_outlined,
                                size: 32,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              _selectedTab == 0
                                  ? 'No pending applications'
                                  : 'No accepted applications',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _selectedTab == 0
                                  ? 'New applicants will appear here.'
                                  : 'Accepted applicants will appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 13, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadData,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                        itemCount: (_selectedTab == 0
                                ? _applications.where((app) => !_isAccepted(app))
                                : _applications.where(_isAccepted))
                            .length,
                        itemBuilder: (context, i) {
                          final visibleApplications = _selectedTab == 0
                              ? _applications.where((app) => !_isAccepted(app)).toList()
                              : _applications.where(_isAccepted).toList();
                          final app = visibleApplications[i];
                          final status = app['status'] ?? 'submitted';
                          final displayStatus = _statusDisplay(status);
                          final color = _statusColor(status);
                          final initials = _getInitials(app['employee_name'] ?? 'U');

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
                                            app['employee_name'] ?? 'Unknown',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            app['job_title'] ?? 'Job',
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
                                        displayStatus,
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
                                      app['job_location'] ?? 'N/A',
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
                                      app['employee_email'] ?? 'N/A',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.faint,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Applied: ${_formatDate(app['applied_at'])}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.muted,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () {
                                          appState.setSelectedApplicationId(
                                            app['id']?.toString(),
                                          );
                                          appState.setSelectedDriver({
                                            'name': app['employee_name'] ?? 'Unknown',
                                            'role': app['job_title'] ?? 'Job',
                                            'license_class': 'N/A',
                                            'experience': 'N/A',
                                            'location': app['job_location'] ?? 'N/A',
                                            'initials': initials,
                                            'color': color.value,
                                            'phone': app['employee_phone'] ?? '+255712345678',
                                            'email': app['employee_email'] ?? 'unknown@email.com',
                                            'employee_id': app['employee_id'],
                                            'application_id': app['id'],
                                            'status': status,
                                          }, fromApplication: true);
                                          appState.navigateTo('driverProfile');
                                        },
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.primary,
                                          side: BorderSide(color: AppColors.border),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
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

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  }

  String _formatDate(dynamic dateValue) {
    if (dateValue == null) return 'N/A';
    try {
      final date = DateTime.parse(dateValue);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return dateValue.toString();
    }
  }
}