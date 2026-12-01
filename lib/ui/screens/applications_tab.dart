import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../domain/models/application.dart';
import '../../services/api_service.dart';
import '../widgets/status_badge.dart';
import '../widgets/app_card.dart';

class ApplicationsTab extends StatefulWidget {
  const ApplicationsTab({super.key});

  @override
  State<ApplicationsTab> createState() => _ApplicationsTabState();
}

class _ApplicationsTabState extends State<ApplicationsTab> {
  List<ApplicationItem> _applications = [];
  bool _isLoading = true;
  String _selectedTab = 'All';

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  Future<void> _loadApplications() async {
    setState(() => _isLoading = true);
    final result = await ApiService.getMyApplications();
    if (result['success']) {
      final List data = result['data'] ?? [];
      setState(() {
        _applications = data.map((json) => ApplicationItem.fromJson(json)).toList();
        _isLoading = false;
      });
    } else {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to load applications'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  BadgeType _getBadgeType(ApplicationStatus status) {
    switch (status) {
      case ApplicationStatus.submitted:
        return BadgeType.recruit;
      case ApplicationStatus.underReview:
        return BadgeType.pending;
      case ApplicationStatus.accepted:
        return BadgeType.active;
      case ApplicationStatus.failed:
        return BadgeType.rejected;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ['All', 'Submitted', 'Under Review', 'Accepted', 'Failed'];

    final filteredApps = _applications.where((app) {
      if (_selectedTab == 'All') return true;
      if (_selectedTab == 'Submitted') return app.status == ApplicationStatus.submitted;
      if (_selectedTab == 'Under Review') return app.status == ApplicationStatus.underReview;
      if (_selectedTab == 'Accepted') return app.status == ApplicationStatus.accepted;
      if (_selectedTab == 'Failed') return app.status == ApplicationStatus.failed;
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadApplications,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Applications',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  'Track and manage your job applications',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.muted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Filter tabs
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: tabs.map((tab) {
                final isSelected = _selectedTab == tab;
                return Container(
                  margin: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(tab),
                    selected: isSelected,
                    onSelected: (selected) {
                      if (selected) {
                        setState(() {
                          _selectedTab = tab;
                        });
                      }
                    },
                    selectedColor: AppColors.primaryDeep,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.muted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected ? AppColors.primaryDeep : AppColors.border,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredApps.isEmpty
                    ? const Center(
                        child: Text(
                          'No applications in this section',
                          style: TextStyle(fontSize: 13, color: AppColors.muted),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 6, 18, 100),
                        itemCount: filteredApps.length,
                        itemBuilder: (context, index) {
                          final app = filteredApps[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AppCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              app.jobTitle,
                                              style: const TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.text,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                const Icon(Icons.location_on_outlined,
                                                    size: 13, color: AppColors.faint),
                                                const SizedBox(width: 3),
                                                Expanded(
                                                  child: Text(
                                                    '${app.location}  ·  ${app.referenceNumber}',
                                                    style: const TextStyle(
                                                      fontSize: 11.5,
                                                      color: AppColors.muted,
                                                      fontWeight: FontWeight.w500,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusBadge(
                                        label: app.statusText,
                                        type: _getBadgeType(app.status),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: AppColors.border,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.calendar_today_outlined,
                                              size: 12, color: AppColors.faint),
                                          const SizedBox(width: 4),
                                          Text(
                                            'Applied ${app.appliedDate}',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.muted,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const Icon(
                                        Icons.arrow_forward_ios_rounded,
                                        size: 12,
                                        color: AppColors.faint,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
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