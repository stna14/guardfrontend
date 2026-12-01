import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';

class FilterModal extends StatefulWidget {
  const FilterModal({super.key});

  @override
  State<FilterModal> createState() => _FilterModalState();
}

class _FilterModalState extends State<FilterModal> {
  late String _tempCategory;
  late String _tempCountry;
  late String _tempExperience;
  late String _tempEducation;
  late String _tempSort;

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
    'Specialized'
  ];
  final countries = ['Any', 'UAE', 'Qatar', 'Saudi Arabia', 'Tanzania', 'Kenya'];
  final experiences = ['Any', 'Entry level', '2+ years', '5+ years'];
  final educations = ['Any', 'Secondary', 'Diploma', 'Degree'];
  final sorts = ['Newest first', 'Oldest first', 'Deadline approaching'];

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _tempCategory = appState.selectedCategory;
    _tempCountry = appState.selectedCountry;
    _tempExperience = appState.selectedExperience;
    _tempEducation = appState.selectedEducation;
    _tempSort = appState.selectedSort;
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          InputDecorator(
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.bg,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                items: items.map((item) {
                  return DropdownMenuItem(
                    value: item,
                    child: Text(item, style: const TextStyle(fontSize: 14)),
                  );
                }).toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: AppColors.text),
          onPressed: () => appState.navigateTo('allJobs'),
        ),
        title: const Text(
          'Filter Jobs',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              appState.resetFilters();
              setState(() {
                _tempCategory = 'Any';
                _tempCountry = 'Any';
                _tempExperience = 'Any';
                _tempEducation = 'Any';
                _tempSort = 'Newest first';
              });
            },
            child: const Text(
              'Reset',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDropdown(
                      'GUARD ROLE',
                      _tempCategory,
                      categories,
                      (v) => setState(() => _tempCategory = v!),
                    ),
                    _buildDropdown(
                      'COUNTRY',
                      _tempCountry,
                      countries,
                      (v) => setState(() => _tempCountry = v!),
                    ),
                    _buildDropdown(
                      'EXPERIENCE LEVEL',
                      _tempExperience,
                      experiences,
                      (v) => setState(() => _tempExperience = v!),
                    ),
                    _buildDropdown(
                      'EDUCATION LEVEL',
                      _tempEducation,
                      educations,
                      (v) => setState(() => _tempEducation = v!),
                    ),
                    const Divider(height: 32, color: AppColors.border),
                    _buildDropdown(
                      'SORT BY',
                      _tempSort,
                      sorts,
                      (v) => setState(() => _tempSort = v!),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    // Apply filters individually using the new setters
                    appState.setSelectedCategory(_tempCategory);
                    appState.setSelectedCountry(_tempCountry);
                    appState.setSelectedExperience(_tempExperience);
                    appState.setSelectedEducation(_tempEducation);
                    appState.setSelectedSort(_tempSort);
                    appState.navigateTo('allJobs');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.orange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Show jobs',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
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
