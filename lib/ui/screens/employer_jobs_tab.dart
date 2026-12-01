import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';

class EmployerJobsTab extends StatefulWidget {
  const EmployerJobsTab({super.key});

  @override
  State<EmployerJobsTab> createState() => _EmployerJobsTabState();
}

class _EmployerJobsTabState extends State<EmployerJobsTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const List<String> _tabs = [
    'All',
    'Active',
    'Pending',
    'Closed',
  ];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _loadJobs();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadJobs() async {
    final appState = Provider.of<AppState>(context, listen: false);
    setState(() => _isLoading = true);
    await appState.loadEmployerJobs();
    if (mounted) setState(() => _isLoading = false);
  }

  List<Map<String, dynamic>> _filterByStatus(
      List<Map<String, dynamic>> all, int idx) {
    if (idx == 0) return all;
    if (idx == 1) {
      return all.where((j) {
        final s = j['status']?.toString().toLowerCase() ?? '';
        return s == 'published' || s == 'applications_open';
      }).toList();
    }
    if (idx == 2) {
      return all.where((j) {
        final s = j['status']?.toString().toLowerCase() ?? '';
        return s == 'review';
      }).toList();
    }
    if (idx == 3) {
      return all.where((j) {
        final s = j['status']?.toString().toLowerCase() ?? '';
        return s == 'filled' || s == 'cancelled' || s == 'applications_closed';
      }).toList();
    }
    return all;
  }

  IconData _iconForTitle(String title) {
    final t = title.toLowerCase();
    if (t.contains('fuel') || t.contains('transport')) return Icons.security_rounded;
    if (t.contains('delivery')) return Icons.local_post_office_rounded;
    if (t.contains('passenger') || t.contains('chauffeur')) return Icons.shield_rounded;
    return Icons.work_rounded;
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s == 'published' || s == 'applications_open') return AppColors.success;
    if (s == 'review') return AppColors.orange;
    if (s == 'filled' || s == 'applications_closed' || s == 'cancelled') return AppColors.danger;
    return AppColors.muted;
  }

  String _displayStatus(String status) {
    final s = status.toLowerCase();
    if (s == 'published') return 'Active';
    if (s == 'applications_open') return 'Open';
    if (s == 'review') return 'Pending';
    if (s == 'filled') return 'Filled';
    if (s == 'applications_closed') return 'Closed';
    if (s == 'cancelled') return 'Cancelled';
    return status;
  }

  void _handlePostJob(AppState appState) {
    if (appState.hasActiveSubscription) {
      appState.navigateTo('postJob');
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Subscription required'),
        content: const Text('Please subscribe to a plan before posting a job.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () { Navigator.pop(context); appState.navigateTo('subscription'); },
            child: const Text('Subscribe'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final allJobs = appState.employerJobs;
    final jobs = _filterByStatus(allJobs, _tabController.index);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Column(
        children: [
          // Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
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
                            'My Jobs',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.text,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Track job listings and manage applicant responses',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => _handlePostJob(appState),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.recruitBlue,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.add_rounded,
                            color: AppColors.primary, size: 20),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.muted,
                  indicatorColor: AppColors.primary,
                  labelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  tabs: _tabs.map((t) => Tab(text: t)).toList(),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : jobs.isEmpty
                    ? _EmptyState(
                        onPost: () => _handlePostJob(appState),
                        message: allJobs.isEmpty
                            ? "You haven't posted any jobs yet."
                            : 'No jobs in this category.',
                      )
                     : RefreshIndicator(
                        onRefresh: _loadJobs,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(18, 14, 18, 104),
                          itemCount: jobs.length,
                          itemBuilder: (context, i) {
                            final job = jobs[i];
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
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: AppColors.recruitBlue,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          _iconForTitle(job['title']?.toString() ?? ''),
                                          color: AppColors.primary,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              job['title']?.toString() ?? 'Job',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.text,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${job['location'] ?? '—'}',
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
                                            horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: _statusColor(
                                                  job['status']?.toString() ?? '')
                                              .withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          _displayStatus(job['status']?.toString() ?? ''),
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: _statusColor(job['status']?.toString() ?? ''),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      const Icon(Icons.calendar_today_rounded,
                                          size: 12, color: AppColors.faint),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Deadline: ${job['application_deadline'] ?? '—'}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppColors.faint,
                                        ),
                                      ),
                                      const Spacer(),
                                      const Icon(Icons.people_alt_rounded,
                                          size: 12, color: AppColors.faint),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${job['remaining_vacancies'] ?? 0} Vacancies',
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
                                      onPressed: () {
                                        appState.setSelectedJobIdForApplications(
                                          job['id']?.toString(),
                                        );
                                        appState.navigateTo('employerApplications');
                                      },
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: AppColors.primary,
                                        side: const BorderSide(color: AppColors.primary),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 10),
                                      ),
                                      child: const Text(
                                        'View Applications →',
                                        style: TextStyle(
                                          fontSize: 12.5,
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
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onPost;
  final String message;
  const _EmptyState({required this.onPost, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.recruitBlue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.work_outline_rounded,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No jobs posted yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onPost,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Post a Job'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
