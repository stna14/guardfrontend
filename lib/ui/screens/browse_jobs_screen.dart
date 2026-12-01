import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../widgets/job_list_item.dart';

class BrowseJobsScreen extends StatelessWidget {
  const BrowseJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final jobs = appState.filteredJobs;

    final categories = [
      'Any',
      'Corporate',
      'Logistics',
      'Passenger',
      'Delivery',
      'Construction',
      'Warehouse',
      'Emergency',
      'Agricultural',
      'Specialized',
    ];

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () => appState.goBack(),
        ),
        title: const Text(
          'All Security Jobs',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Input & Filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      onChanged: (v) => appState.updateSearchQuery(v),
                      decoration: InputDecoration(
                        hintText: 'Search by job title, country...',
                        hintStyle: const TextStyle(
                          fontSize: 13,
                          color: AppColors.faint,
                        ),
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.faint, size: 20),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              const BorderSide(color: AppColors.border),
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
                      child: const Icon(
                        Icons.tune_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Horizontal Filter Chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Row(
                children: categories.map((cat) {
                  final isSelected = appState.selectedCategory == cat;
                  return Container(
                    margin: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text(cat),
                      selected: isSelected,
                      onSelected: (selected) {
                        if (selected) {
                          appState.setSelectedCategory(cat);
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
                          color: isSelected
                              ? AppColors.primaryDeep
                              : AppColors.border,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Count Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${jobs.length} jobs found',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.faint,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => appState.navigateTo('filterModal'),
                    child: const Text(
                      'Filters & Sort',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Job List
            Expanded(
              child: jobs.isEmpty
                  ? const Center(
                      child: Text(
                        'No matching jobs found',
                        style: TextStyle(fontSize: 13, color: AppColors.muted),
                      ),
                    )
                  : ListView.builder(
                      itemCount: jobs.length,
                      itemBuilder: (context, index) {
                        final job = jobs[index];
                        return JobListItem(
                          job: job,
                          onTap: () =>
                              appState.navigateTo('jobDetail', job: job),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
