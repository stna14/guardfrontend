import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class PostJobScreen extends StatefulWidget {
  const PostJobScreen({super.key});

  @override
  State<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends State<PostJobScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _positionsController = TextEditingController();
  final _requirementsController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _regionController = TextEditingController(); // free text region

  // ----- Dynamic data from backend -----
  List<Map<String, dynamic>> _countries = [];
  List<Map<String, dynamic>> _skills = [];

  // Selected skill names are informational hints attached to the job.
  List<String> _requiredSkills = [];

  // ----- Selected IDs -----
  String? _selectedCountryId;
  String? _employmentType;
  DateTime? _deadline;

  // ----- Loading state -----
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final countries = await ApiService.getCountries();
      final skills = await ApiService.getSkills();

      if (!mounted) return;
      setState(() {
        _countries = countries;
        _skills = skills;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load data: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 14)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  String _extractErrorMessage(dynamic detail) {
    if (detail == null) return 'Failed to create job';
    if (detail is String) return detail;
    if (detail is List) {
      try {
        return detail
            .map((e) {
              if (e is Map) {
                final loc = (e['loc'] as List?)?.join(' -> ') ?? '';
                final msg = e['msg']?.toString() ?? '';
                return loc.isNotEmpty ? '$loc: $msg' : msg;
              }
              return e.toString();
            })
            .join('\n');
      } catch (_) {
        return detail.toString();
      }
    }
    if (detail is Map) return detail.toString();
    return detail.toString();
  }

  void _submit() async {
    // ✅ Form validators run first
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCountryId == null ||
        _employmentType == null ||
        _deadline == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete all required fields')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final result = await ApiService.createJob(
        title: _titleController.text.trim(),
        // ✅ Now sends the real description from the controller
        description: _descriptionController.text.trim(),
        requirements: _requirementsController.text.trim().isNotEmpty
            ? _requirementsController.text.trim()
            : null,
        countryId: _selectedCountryId!,
        regionName: _regionController.text.trim(),
        location: _regionController.text.trim(),
        totalVacancies: int.tryParse(_positionsController.text) ?? 1,
        applicationDeadline: _deadline!.toIso8601String().split('T').first,
        employmentType: _employmentType!,
        status: 'review',
        requiredSkills: _requiredSkills,
      );

      if (result['success']) {
        appState.addEmployerJob({
          'id': result['id'],
          'job_reference': result['job_reference'],
          'title': _titleController.text.trim(),
          'status': 'review',
          'applications': 0,
          'created_at': DateTime.now().toIso8601String(),
        });
        appState.clearPostJobForm();
        appState.navigateTo('employerDashboard');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Job submitted for review!')),
        );
      } else {
        setState(() => _error = _extractErrorMessage(result['message']));
      }
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildPreferredSkills() {
    final groupedSkills = <String, List<Map<String, dynamic>>>{};
    for (final skill in _skills) {
      final category = (skill['category'] ?? 'Other').toString().trim();
      groupedSkills.putIfAbsent(
        category.isEmpty ? 'Other' : category,
        () => [],
      ).add(skill);
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Preferred Skills (Optional)',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            "These skills will be shown to guards as a hint. Guards can still apply even if they don't have them.",
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          if (_skills.isEmpty)
            const Text(
              'Skills are currently unavailable. You can still post the job.',
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            )
          else
            ...groupedSkills.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 7,
                      runSpacing: 2,
                      children: entry.value.map((skill) {
                        final name = (skill['name'] ?? '').toString().trim();
                        if (name.isEmpty) return const SizedBox.shrink();
                        final selected = _requiredSkills.contains(name);
                        return FilterChip(
                          label: Text(name),
                          selected: selected,
                          onSelected: (value) {
                            setState(() {
                              if (value) {
                                if (!_requiredSkills.contains(name)) {
                                  _requiredSkills.add(name);
                                }
                              } else {
                                _requiredSkills.remove(name);
                              }
                            });
                          },
                          selectedColor: AppColors.primary.withValues(
                            alpha: 0.14,
                          ),
                          checkmarkColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: selected
                                ? AppColors.primary
                                : AppColors.text,
                            fontSize: 11.5,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ----- UI helpers -----
  InputDecoration _decoration(String label, {String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null
          ? Icon(icon, color: AppColors.faint, size: 20)
          : null,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
    );
  }

  // ----- Country Autocomplete (searchable) -----
  Widget _buildCountryAutocomplete() {
    return RawAutocomplete<Map<String, dynamic>>(
      optionsBuilder: (TextEditingValue textEditingValue) {
        final input = textEditingValue.text.toLowerCase().trim();
        if (input.isEmpty) return _countries;
        return _countries.where((country) {
          final name = (country['name'] ?? '').toString().toLowerCase();
          final iso = (country['iso_code_2'] ?? '').toString().toLowerCase();
          return name.contains(input) || iso.contains(input);
        }).toList();
      },
      displayStringForOption: (country) => country['name'] ?? '',
      fieldViewBuilder:
          (context, textEditingController, focusNode, onFieldSubmitted) {
            if (_selectedCountryId != null &&
                textEditingController.text.isEmpty) {
              final selectedCountry = _countries.firstWhere(
                (c) => c['id'] == _selectedCountryId,
                orElse: () => {},
              );
              if (selectedCountry.isNotEmpty) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  textEditingController.text = selectedCountry['name'] ?? '';
                });
              }
            }
            return TextField(
              controller: textEditingController,
              focusNode: focusNode,
              decoration: _decoration('Country', icon: Icons.public_rounded),
              onChanged: (value) {
                if (value.isEmpty) {
                  setState(() {
                    _selectedCountryId = null;
                  });
                }
              },
            );
          },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final country = options.elementAt(index);
                  final name = country['name'] ?? 'Unknown';
                  final iso = country['iso_code_2'] ?? '';
                  return InkWell(
                    onTap: () => onSelected(country),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$name ($iso)',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
      onSelected: (selected) {
        final id = selected['id'] ?? '';
        setState(() {
          _selectedCountryId = id;
        });
      },
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _positionsController.dispose();
    _requirementsController.dispose();
    _descriptionController.dispose();
    _regionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () {
            final appState = Provider.of<AppState>(context, listen: false);
            appState.screenStack.isNotEmpty
                ? appState.goBack()
                : appState.navigateTo('employerDashboard');
          },
        ),
        title: const Text(
          'Post a Job',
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
                    onPressed: _loadData,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
                children: [
                  // Job Title
                  TextFormField(
                    controller: _titleController,
                    decoration: _decoration(
                      'Job Title',
                      hint: 'e.g. Night Security Guard',
                      icon: Icons.work_rounded,
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Required';
                      if (v.trim().length < 3) {
                        return 'Minimum 3 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Country (Autocomplete)
                  _buildCountryAutocomplete(),
                  const SizedBox(height: 14),

                  // Region (Free text)
                  TextFormField(
                    controller: _regionController,
                    decoration: _decoration(
                      'Region',
                      hint: 'e.g. Dar es Salaam',
                      icon: Icons.location_on_outlined,
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Required';
                      if (v.trim().length < 2) return 'Minimum 2 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Employment Type
                  DropdownButtonFormField<String>(
                    value: _employmentType,
                    decoration: _decoration(
                      'Employment Type',
                      icon: Icons.schedule_rounded,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'full_time',
                        child: Text('Full Time'),
                      ),
                      DropdownMenuItem(
                        value: 'part_time',
                        child: Text('Part Time'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _employmentType = v),
                    validator: (v) => v == null ? 'Required' : null,
                  ),
                  const SizedBox(height: 14),

                  // Number of Positions
                  TextFormField(
                    controller: _positionsController,
                    keyboardType: TextInputType.number,
                    decoration: _decoration(
                      'Number of Positions',
                      hint: 'e.g. 5',
                      icon: Icons.numbers_rounded,
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Required';
                      final n = int.tryParse(v.trim());
                      if (n == null || n < 1) return 'Enter a valid number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Deadline
                  InkWell(
                    onTap: _pickDeadline,
                    borderRadius: BorderRadius.circular(12),
                    child: InputDecorator(
                      decoration: _decoration(
                        'Application Deadline',
                        icon: Icons.calendar_today_rounded,
                      ),
                      child: Text(
                        _deadline == null
                            ? 'Select a date'
                            : _deadline!.toIso8601String().split('T').first,
                        style: TextStyle(
                          color: _deadline == null
                              ? AppColors.faint
                              : AppColors.text,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Requirements
                  TextFormField(
                    controller: _requirementsController,
                    maxLines: 4,
                    decoration: _decoration(
                      'Job Requirements',
                      hint: 'List key requirements…',
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Description (now required)
                  TextFormField(
                    controller: _descriptionController,
                    maxLines: 5,
                    decoration: _decoration(
                      'Job Description',
                      hint:
                          'Describe the role, responsibilities, and benefits (min 10 characters)…',
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Required';
                      if (v.trim().length < 10) {
                        return 'Minimum 10 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  _buildPreferredSkills(),
                  const SizedBox(height: 24),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Submit Job Request',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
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
