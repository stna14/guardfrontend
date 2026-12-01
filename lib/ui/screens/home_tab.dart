import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../widgets/job_card.dart';
import '../widgets/category_chip.dart';
import '../../domain/models/job.dart';
import '../../services/api_service.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  List<Job> _jobs = [];
  bool _isLoading = true;
  String? _error;

  List<Map<String, dynamic>> _categories = [];
  String? _selectedCategoryId;

  @override
  void initState() {
    super.initState();
    _fetchCategoriesAndJobs();
    // Load unread notification count for the bell badge
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Provider.of<AppState>(context, listen: false).loadUnreadCount();
      }
    });
  }

  Future<void> _fetchCategoriesAndJobs() async {
    await Future.wait([_fetchCategories(), _fetchJobs()]);
  }

  Future<void> _fetchCategories() async {
    try {
      final categories = await ApiService.getJobCategories();
      setState(() {
        _categories = List<Map<String, dynamic>>.from(categories);
      });
    } catch (e) {
      // ignore: keep UI clean
    }
  }

  Future<void> _fetchJobs() async {
    final appState = Provider.of<AppState>(context, listen: false);
    setState(() {
      _isLoading = true;
      _error = null;
    });

    String? categoryId = _selectedCategoryId;
    String? search = appState.searchQuery.isNotEmpty
        ? appState.searchQuery
        : null;

    final result = await ApiService.getJobs(
      categoryId: categoryId,
      search: search,
      sortBy: 'newest',
      limit: 50,
      offset: 0,
    );

    if (result['success']) {
      final data = result['data'];
      List<Job> jobList = [];

      if (data is List) {
        jobList = data.map((j) => Job.fromJson(j)).toList();
      } else if (data is Map && data.containsKey('jobs')) {
        jobList = (data['jobs'] as List).map((j) => Job.fromJson(j)).toList();
      } else if (data is Map && data.containsKey('items')) {
        jobList = (data['items'] as List).map((j) => Job.fromJson(j)).toList();
      }

      setState(() {
        _jobs = jobList;
        _isLoading = false;
      });

      // Update AppState
      appState.setJobs(jobList);

      // Sync saved statuses
      final savedResult = await ApiService.getSavedJobIds();
      if (savedResult['success']) {
        final savedIds = savedResult['savedJobIds'] as List<String>;
        appState.markSavedJobs(savedIds);
      }
    } else {
      setState(() {
        _error = result['message'] ?? 'Failed to load jobs';
        _isLoading = false;
      });
    }
  }

  IconData _getCategoryIcon(String cat) {
    final lower = cat.toLowerCase();
    if (lower.contains('corporate')) return Icons.security_rounded;
    if (lower.contains('logistics')) return Icons.shield_rounded;
    if (lower.contains('passenger')) return Icons.directions_bus_rounded;
    if (lower.contains('delivery')) return Icons.local_post_office_rounded;
    if (lower.contains('construction')) return Icons.construction_rounded;
    if (lower.contains('warehouse')) return Icons.inventory_2_rounded;
    if (lower.contains('emergency')) return Icons.medical_services_rounded;
    if (lower.contains('agricultural')) return Icons.agriculture_rounded;
    if (lower.contains('specialized')) return Icons.warning_rounded;
    return Icons.security_outlined;
  }

  Map<String, dynamic>? _findCategoryByName(String name) {
    for (final c in _categories) {
      if (c['name'] == name) return c;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    List<String> categoryNames = ['All Guards'];
    categoryNames.addAll(_categories.map((c) => c['name'] as String).toList());

    final availableJobs = _jobs.take(4).toList();
    final moreJobs = _jobs.skip(4).take(4).toList();

    String greeting = 'Good Morning';
    final hour = DateTime.now().hour;
    if (hour >= 12 && hour < 17) {
      greeting = 'Good Afternoon';
    } else if (hour >= 17) {
      greeting = 'Good Evening';
    }

    return RefreshIndicator(
      onRefresh: _fetchJobs,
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
                        '$greeting,',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appState.regFullName.isNotEmpty
                            ? appState.regFullName
                            : 'Guard',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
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
                                border: Border.all(
                                  color: AppColors.border,
                                ),
                              ),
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
                    ],
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) {
                        appState.updateSearchQuery(v);
                        _fetchJobs();
                      },
                      decoration: InputDecoration(
                        hintText: 'Search by job title, country...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: AppColors.faint,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: AppColors.faint,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.border,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => appState.navigateTo('filterModal'),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Category Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                children: categoryNames.map((catName) {
                  final isSelected =
                      (_selectedCategoryId == null &&
                          catName == 'All Guards') ||
                      (catName != 'All Guards' &&
                          _categories.any(
                            (c) =>
                                c['name'] == catName &&
                                c['id'] == _selectedCategoryId,
                          ));
                  return CategoryChipItem(
                    label: catName,
                    icon: _getCategoryIcon(catName),
                    isSelected: isSelected,
                    onTap: () {
                      if (catName == 'All Guards') {
                        setState(() => _selectedCategoryId = null);
                      } else {
                        final category = _findCategoryByName(catName);
                        setState(
                          () =>
                              _selectedCategoryId = category?['id'] as String?,
                        );
                      }
                      _fetchJobs();
                    },
                  );
                }).toList(),
              ),
            ),

            // Content
            if (_isLoading)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        'Error loading jobs',
                        style: TextStyle(
                          fontSize: 16,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: Colors.red),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _fetchJobs,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else if (_jobs.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: Text(
                    'No jobs available right now.\nCheck back later!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted),
                  ),
                ),
              )
            else
              Column(
                children: [
                  // Available Jobs
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Available Jobs',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => appState.navigateTo('allJobs'),
                          child: Text(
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
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.1,
                        ),
                    itemCount: availableJobs.length,
                    itemBuilder: (context, index) {
                      final job = availableJobs[index];
                      return JobCard(
                        job: job,
                        onTap: () => appState.navigateTo('jobDetail', job: job),
                        onSaveToggle: () => appState.toggleSaveJob(job),
                      );
                    },
                  ),

                  // More Jobs
                  if (moreJobs.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'More Security Roles',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => appState.navigateTo('allJobs'),
                            child: Text(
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
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.1,
                          ),
                      itemCount: moreJobs.length,
                      itemBuilder: (context, index) {
                        final job = moreJobs[index];
                        return JobCard(
                          job: job,
                          onTap: () =>
                              appState.navigateTo('jobDetail', job: job),
                          onSaveToggle: () => appState.toggleSaveJob(job),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 100),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
