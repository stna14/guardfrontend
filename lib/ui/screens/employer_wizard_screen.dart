// =============================================================================
// EmployerWizardScreen
// -----------------------------------------------------------------------------
// 5-step wizard for employer registration. Step 1 is locked to Company only
// via UI hardcode (revert `_registrationType` + `_loadEmployerProfile` guard
// to re-enable Individual later). Progress is saved and resumed across app
// restarts.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class EmployerWizardScreen extends StatefulWidget {
  const EmployerWizardScreen({super.key});

  @override
  State<EmployerWizardScreen> createState() => _EmployerWizardScreenState();
}

class _EmployerWizardScreenState extends State<EmployerWizardScreen> {
  static const int _totalSteps = 4;

  int _currentStep = 1;
  late final PageController _pageController;

  // ----- Controllers -----
  final _companyNameController = TextEditingController();
  final _contactPersonNameController = TextEditingController();
  final _contactPersonPositionController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _nidaNumberController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _websiteController = TextEditingController();
  final _regionController = TextEditingController();

  // Country dropdown
  List<Map<String, dynamic>> _countries = [];
  String _selectedCountryId = '';
  String _selectedCountryName = '';
  bool _isLoadingCountries = true;

  // Document
  String _businessLicenseDocId = '';
  bool _isUploading = false;

  // Submission
  // ignore: prefer_final_fields
  bool _isSubmitting = false;
  String? _submitError;

  // Registration type (hardcoded to COMPANY — UI-only restriction)
  String _registrationType = 'COMPANY';

  // ============================================================
  // INIT – Auto-resume
  // ============================================================

  @override
  void initState() {
    super.initState();
    final appState = Provider.of<AppState>(context, listen: false);
    _currentStep = appState.employerWizardStep.clamp(1, _totalSteps).toInt();
    _pageController = PageController(initialPage: _currentStep - 1);
    _fetchCountries();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadEmployerProfile(appState);
    });
  }

  Future<void> _fetchCountries() async {
    final result = await ApiService.getCountries();
    if (!mounted) return;
    setState(() {
      _countries = result;
      _isLoadingCountries = false;
      if (_countries.isNotEmpty) {
        final tz = _countries.firstWhere(
          (c) => c['iso_code_2'] == 'TZ',
          orElse: () => _countries.first,
        );
        _selectedCountryId = tz['id'] ?? '';
        _selectedCountryName = tz['name'] ?? '';
      }
    });
  }

  Future<void> _loadEmployerProfile(AppState appState) async {
    await appState.loadEmployerProfile();

    // UI-only restriction: keep COMPANY regardless of the profile value.
    // Revert this block to re-enable Individual.
    final savedType = appState.empRegistrationType.toUpperCase();
    if (savedType == 'COMPANY') {
      _registrationType = savedType;
    }
    // If savedType is INDIVIDUAL or empty, _registrationType stays 'COMPANY'.

    setState(() {
      _selectedCountryId = appState.empCountryId;
      _selectedCountryName = appState.empCountryName;
      _companyNameController.text = appState.empCompanyName;
      _contactPersonNameController.text = appState.empContactPersonName;
      _contactPersonPositionController.text = appState.empContactPersonPosition;
      _fullNameController.text = appState.empFullName;
      _nidaNumberController.text = appState.empNidaNumber;
      _phoneController.text = appState.empPhone;
      _emailController.text = appState.empEmail;
      _addressController.text = appState.empAddress;
      _websiteController.text = appState.empWebsite;
      _regionController.text = appState.empRegionName;
      _businessLicenseDocId = appState.empBusinessLicenseDocId;

      _currentStep = appState.employerWizardStep.clamp(1, _totalSteps).toInt();
      if (_currentStep > 1 && _registrationType.isNotEmpty) {
        _pageController.jumpToPage(_currentStep - 1);
      } else if (_registrationType.isEmpty) {
        _currentStep = 1;
        _pageController.jumpToPage(0);
      }
    });
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _contactPersonNameController.dispose();
    _contactPersonPositionController.dispose();
    _fullNameController.dispose();
    _nidaNumberController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _websiteController.dispose();
    _regionController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  // ============================================================
  // UI HELPERS (shared with employee wizard style)
  // ============================================================

  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration({String? hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.faint),
      filled: true,
      fillColor: Colors.white,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F9FC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title.toUpperCase(),
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  letterSpacing: 1.0,
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _stepHeader({
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.12),
            AppColors.primary.withValues(alpha: 0.03),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () {
            if (_currentStep > 1) {
              setState(() => _currentStep--);
              _pageController.previousPage(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            } else {
              appState.navigateTo('login');
            }
          },
        ),
        title: const Text(
          'Create Account',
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
            _buildStepTrack(_currentStep),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildTypeStep(),
                  _buildDetailsStep(),
                  _buildDocumentsStep(),
                  _buildReviewStep(),
                ],
              ),
            ),
            _buildNavigationButtons(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // STEP TRACK — numbered circles with labels
  // ============================================================

  Widget _buildStepTrack(int currentStep) {
    const labels = ['Type', 'Details', 'Docs', 'Review'];
    const double circleSize = 30;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      color: Colors.white,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(labels.length * 2 - 1, (index) {
          // Connector
          if (index.isOdd) {
            final stepBefore = (index ~/ 2) + 1;
            final isFilled = stepBefore < currentStep;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: circleSize / 2 - 1),
                child: Container(
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: isFilled ? AppColors.primary : AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            );
          }

          // Circle + label
          final stepNum = (index ~/ 2) + 1;
          final isDone = stepNum < currentStep;
          final isCurrent = stepNum == currentStep;
          final filled = isDone || isCurrent;

          return SizedBox(
            width: 54,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: circleSize,
                  height: circleSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? AppColors.primary : Colors.white,
                    border: Border.all(
                      color: filled ? AppColors.primary : AppColors.border,
                      width: 2,
                    ),
                    boxShadow: isCurrent
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.25),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: isDone
                      ? const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: Colors.white,
                        )
                      : Text(
                          '$stepNum',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: isCurrent ? Colors.white : AppColors.muted,
                          ),
                        ),
                ),
                const SizedBox(height: 5),
                Text(
                  labels[stepNum - 1],
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
                    color: isCurrent ? AppColors.primary : AppColors.muted,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  // ============================================================
  // STEP 1 — CHOOSE TYPE (Company-only UI)
  // ============================================================

  Widget _buildTypeStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepHeader(
            title: 'Registration Type',
            subtitle: 'You are registering as a Company.',
            icon: Icons.badge_outlined,
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: _buildTypeCard(
                context,
                title: 'Company',
                subtitle: 'Registered business, agency or institution',
                icon: Icons.business_rounded,
                color: AppColors.primary,
                isSelected: true,
                onTap: () {},
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildTypeCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? color.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? color : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.15),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: isSelected ? color : color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                icon,
                size: 36,
                color: isSelected ? Colors.white : color,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: isSelected ? color : AppColors.text,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? AppColors.muted : AppColors.faint,
                height: 1.4,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_rounded, size: 14, color: Colors.white),
                    SizedBox(width: 4),
                    Text(
                      'Selected',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================================
  // STEP 2 — DETAILS
  // ============================================================

  Widget _buildDetailsStep() {
    final isCompany = _registrationType == 'COMPANY';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepHeader(
            title: isCompany ? "Let's set up your agency" : "Let's get started",
            subtitle: isCompany
                ? 'Tell us about your agency so guards can find and trust you.'
                : 'Tell us a bit about yourself to begin your employer profile.',
            icon: isCompany
                ? Icons.business_outlined
                : Icons.person_outline_rounded,
          ),

          // Identity
          _buildSection(
            title: isCompany ? 'Agency Details' : 'Your Details',
            children: isCompany
                ? [
                    _fieldLabel('Agency Name'),
                    TextField(
                      controller: _companyNameController,
                      decoration: _fieldDecoration(
                        hint: 'e.g., SecureGuard Agency',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel('Contact Person Name'),
                    TextField(
                      controller: _contactPersonNameController,
                      decoration: _fieldDecoration(hint: 'e.g., Ahmed Hassan'),
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel('Contact Person Position'),
                    TextField(
                      controller: _contactPersonPositionController,
                      decoration: _fieldDecoration(
                        hint: 'e.g., Operations Manager',
                      ),
                    ),
                  ]
                : [
                    _fieldLabel('Full Name'),
                    TextField(
                      controller: _fullNameController,
                      decoration: _fieldDecoration(hint: 'e.g., Ahmed Hassan'),
                    ),
                    const SizedBox(height: 14),
                    _fieldLabel('NIDA Number'),
                    TextField(
                      controller: _nidaNumberController,
                      decoration: _fieldDecoration(
                        hint: 'Enter your NIDA number',
                      ),
                    ),
                  ],
          ),

          // Contact
          _buildSection(
            title: 'Contact Information',
            children: [
              _fieldLabel('Email'),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _fieldDecoration(hint: 'you@example.com'),
              ),
              const SizedBox(height: 14),
              _fieldLabel('Phone'),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: _fieldDecoration(hint: '+255 7XX XXX XXX'),
              ),
              const SizedBox(height: 14),
              _fieldLabel('Physical Address'),
              TextField(
                controller: _addressController,
                decoration: _fieldDecoration(hint: 'e.g., Nyerere Rd, Dar'),
              ),
              const SizedBox(height: 14),
              _fieldLabel('Website (Optional)'),
              TextField(
                controller: _websiteController,
                decoration: _fieldDecoration(hint: 'https://your-company.com'),
              ),
            ],
          ),

          // Location
          _buildSection(
            title: 'Location',
            children: [
              _fieldLabel('Country'),
              _isLoadingCountries
                  ? const SizedBox(
                      height: 48,
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    )
                  : _buildCountryDropdown(),
              const SizedBox(height: 14),
              _fieldLabel('Region'),
              TextField(
                controller: _regionController,
                decoration: _fieldDecoration(hint: 'e.g., Dar es Salaam'),
              ),
            ],
          ),

          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildCountryDropdown() {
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
            if (_selectedCountryId.isNotEmpty &&
                textEditingController.text.isEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                textEditingController.text = _selectedCountryName;
              });
            }
            return TextField(
              controller: textEditingController,
              focusNode: focusNode,
              decoration: _fieldDecoration(
                hint: 'Search for your country...',
                suffix: const Icon(
                  Icons.search_rounded,
                  size: 20,
                  color: AppColors.muted,
                ),
              ),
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
                              style: const TextStyle(fontSize: 13.5),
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
        final name = selected['name'] ?? '';
        setState(() {
          _selectedCountryId = id;
          _selectedCountryName = name;
        });
        final appState = Provider.of<AppState>(context, listen: false);
        appState.empCountryId = id;
        appState.empCountryName = name;
      },
    );
  }

  // ============================================================
  // STEP 3 — DOCUMENTS
  // ============================================================

  Widget _buildDocumentsStep() {
    final isCompany = _registrationType == 'COMPANY';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepHeader(
            title: 'Upload documents',
            subtitle: isCompany
                ? 'Upload your agency license to verify your agency.'
                : 'Upload a required supporting document for verification.',
            icon: Icons.folder_outlined,
          ),
          _buildSection(
            title: isCompany ? 'Company Documents' : 'Supporting Documents',
            children: [
              _buildUploadBoxWithPreview(
                isCompany
                    ? 'Tap to upload Business License'
                    : 'Tap to upload Supporting Document',
                'PDF, JPG or PNG up to 10MB',
                isUploaded: _businessLicenseDocId.isNotEmpty,
                uploadedPath: _businessLicenseDocId,
                onTap: _uploadBusinessLicense,
              ),
              if (_businessLicenseDocId.isNotEmpty)
                _buildUploadedDocItem(
                  isCompany ? 'Business License' : 'Supporting Document',
                  _businessLicenseDocId,
                  onRemove: () => setState(() => _businessLicenseDocId = ''),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildUploadBoxWithPreview(
    String title,
    String subtitle, {
    required bool isUploaded,
    required String uploadedPath,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: _isUploading ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isUploaded ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.cloud_upload_outlined,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isUploaded ? 'Tap to replace' : subtitle,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.faint,
                    ),
                  ),
                ],
              ),
            ),
            _isUploading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.primary,
                    ),
                  )
                : const Icon(
                    Icons.add_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadedDocItem(
    String title,
    String filePath, {
    required VoidCallback onRemove,
  }) {
    final fileName = filePath.split('/').last;
    return Container(
      padding: const EdgeInsets.all(11),
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.insert_drive_file_rounded,
              color: AppColors.primary,
              size: 17,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.faint,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'View document',
            icon: const Icon(
              Icons.visibility_outlined,
              color: AppColors.primary,
              size: 20,
            ),
            onPressed: () => _viewUploadedDocument(title, filePath),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(
              Icons.close_rounded,
              color: AppColors.danger,
              size: 18,
            ),
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }

  void _viewUploadedDocument(String title, String filePath) {
    final fullUrl = filePath.startsWith('http')
        ? filePath
        : '${ApiService.baseUrl}/$filePath';
    final lowerPath = Uri.tryParse(fullUrl)?.path.toLowerCase() ?? '';
    final isImage = lowerPath.endsWith('.jpg') ||
        lowerPath.endsWith('.jpeg') ||
        lowerPath.endsWith('.png') ||
        lowerPath.endsWith('.gif') ||
        lowerPath.endsWith('.webp') ||
        lowerPath.endsWith('.bmp');

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(
          isImage
              ? 'View this document in the app or open it externally.'
              : 'Open this document in an external app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          if (isImage)
            TextButton.icon(
              onPressed: () {
                Navigator.pop(dialogContext);
                showDialog<void>(
                  context: context,
                  builder: (imageContext) => Dialog(
                    child: InteractiveViewer(
                      child: Image.network(
                        fullUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text('Could not load this image.'),
                        ),
                      ),
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.phone_android_rounded),
              label: const Text('View In App'),
            ),
          TextButton.icon(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final uri = Uri.tryParse(fullUrl);
              if (uri == null || !await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              )) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Could not open document')),
                  );
                }
              }
            },
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Open Externally'),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // UPLOAD METHOD WITH AUTO-SAVE OF STEP 2
  // ============================================================

  Future<void> _uploadBusinessLicense() async {
    if (_isUploading) return;

    final appState = Provider.of<AppState>(context, listen: false);

    bool needsSave = false;
    if (_registrationType == 'COMPANY') {
      if (appState.empCompanyName.isEmpty ||
          appState.empContactPersonName.isEmpty) {
        needsSave = true;
      }
    } else {
      if (appState.empFullName.isEmpty) {
        needsSave = true;
      }
    }

    if (needsSave) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Saving your details first...'),
          backgroundColor: Colors.orange,
        ),
      );
      await _saveDetails();
    }

    try {
      final pick = await ApiService.pickAndUpload(
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (pick['success'] != true) {
        if (mounted) {
          setState(() => _submitError = pick['message'] ?? 'Upload failed');
        }
        return;
      }

      setState(() {
        _isUploading = true;
        _submitError = null;
      });

      final filePath = pick['url'] as String;

      final updateResult = await ApiService.updateEmployerDocument(
        documentId: filePath,
      );
      if (!mounted) return;
      if (!updateResult['success']) {
        throw Exception(
          updateResult['message'] ?? 'Failed to save document reference',
        );
      }

      setState(() => _businessLicenseDocId = filePath);
      appState.empBusinessLicenseDocId = filePath;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Agency license uploaded successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } on PlatformException catch (e) {
      setState(() => _submitError = 'File selection error: ${e.message}');
    } catch (e) {
      setState(() => _submitError = e.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  // ============================================================
  // HELPER: save details
  // ============================================================

  Future<void> _saveDetails() async {
    final appState = Provider.of<AppState>(context, listen: false);
    if (_emailController.text.trim().isEmpty) {
      throw Exception('Company email is required');
    }
    if (_phoneController.text.trim().isEmpty) {
      throw Exception('Company phone is required');
    }
    if (_addressController.text.trim().isEmpty) {
      throw Exception('Physical address is required');
    }
    if (_selectedCountryId.trim().isEmpty) {
      throw Exception('Please select a country');
    }
    if (_regionController.text.trim().isEmpty) {
      throw Exception('Region is required');
    }

    if (_registrationType == 'COMPANY') {
      if (_companyNameController.text.trim().isEmpty ||
          _contactPersonNameController.text.trim().isEmpty ||
          _contactPersonPositionController.text.trim().isEmpty) {
        throw Exception(
          'Company name, contact person name, and position are required',
        );
      }

      final result = await ApiService.saveCompanyDetails(
        companyName: _companyNameController.text,
        contactPersonName: _contactPersonNameController.text,
        contactPersonPosition: _contactPersonPositionController.text,
        phone: _phoneController.text,
        email: _emailController.text,
        address: _addressController.text,
        website: _websiteController.text.isNotEmpty
            ? _websiteController.text
            : null,
        countryId: _selectedCountryId,
        regionName: _regionController.text,
        businessLicenseDocumentId: _businessLicenseDocId.isNotEmpty
            ? _businessLicenseDocId
            : null,
      );

      if (result['success']) {
        appState.empCompanyName = _companyNameController.text;
        appState.empContactPersonName = _contactPersonNameController.text;
        appState.empContactPersonPosition =
            _contactPersonPositionController.text;
      } else {
        throw Exception(result['message'] ?? 'Failed to save company details');
      }
    } else {
      if (_fullNameController.text.trim().isEmpty ||
          _nidaNumberController.text.trim().isEmpty) {
        throw Exception('Full name and NIDA number are required');
      }

      final result = await ApiService.saveIndividualDetails(
        fullName: _fullNameController.text,
        nidaNumber: _nidaNumberController.text.trim(),
        phone: _phoneController.text,
        email: _emailController.text,
        address: _addressController.text,
        website: _websiteController.text.isNotEmpty
            ? _websiteController.text
            : null,
        countryId: _selectedCountryId,
        regionName: _regionController.text,
        businessLicenseDocumentId: _businessLicenseDocId.isNotEmpty
            ? _businessLicenseDocId
            : null,
      );

      if (result['success']) {
        appState.empFullName = _fullNameController.text;
        appState.empNidaNumber = _nidaNumberController.text;
      } else {
        throw Exception(
          result['message'] ?? 'Failed to save individual details',
        );
      }
    }

    appState.empPhone = _phoneController.text;
    appState.empEmail = _emailController.text;
    appState.empAddress = _addressController.text;
    appState.empWebsite = _websiteController.text;
    appState.empCountryId = _selectedCountryId;
    appState.empCountryName = _selectedCountryName;
    appState.empRegionName = _regionController.text;
    appState.empBusinessLicenseDocId = _businessLicenseDocId;
  }

  // ============================================================
  // REVIEW HELPERS
  // ============================================================

  void _goToStep(int step) {
    if (step < 1 || step > _totalSteps) return;
    setState(() => _currentStep = step);
    _pageController.animateToPage(
      step - 1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    Provider.of<AppState>(context, listen: false).employerWizardStep = step;
  }

  Widget _editLink(int step) {
    return GestureDetector(
      onTap: () => _goToStep(step),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.edit_rounded, size: 11, color: AppColors.primary),
            SizedBox(width: 4),
            Text(
              'Edit',
              style: TextStyle(
                fontSize: 10.5,
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    final display = value.isEmpty ? 'Not provided' : value;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              display,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: AppColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // STEP 4 — REVIEW
  // ============================================================

  Widget _buildReviewStep() {
    final isCompany = _registrationType == 'COMPANY';
    final appState = Provider.of<AppState>(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepHeader(
            title: 'Review & Submit',
            subtitle: 'Make sure everything looks correct before continuing.',
            icon: Icons.check_circle_outline_rounded,
          ),

          _buildSection(
            title: 'Account Type',
            trailing: _editLink(1),
            children: [_infoRow('Type', isCompany ? 'Company' : 'Individual')],
          ),

          _buildSection(
            title: isCompany ? 'Company Details' : 'Your Details',
            trailing: _editLink(2),
            children: isCompany
                ? [
                    _infoRow('Company Name', _companyNameController.text),
                    _infoRow(
                      'Contact Person',
                      _contactPersonNameController.text,
                    ),
                    _infoRow('Position', _contactPersonPositionController.text),
                  ]
                : [
                    _infoRow('Full Name', _fullNameController.text),
                    _infoRow('NIDA Number', _nidaNumberController.text),
                  ],
          ),

          _buildSection(
            title: 'Contact & Location',
            trailing: _editLink(2),
            children: [
              _infoRow('Email', _emailController.text),
              _infoRow('Phone', _phoneController.text),
              _infoRow('Address', _addressController.text),
              _infoRow('Country', _selectedCountryName),
              _infoRow('Region', _regionController.text),
              _infoRow('Website', _websiteController.text),
            ],
          ),

          _buildSection(
            title: 'Documents',
            trailing: _editLink(3),
            children: [
              _infoRow(
                'Agency License',
                _businessLicenseDocId.isNotEmpty
                    ? 'Uploaded ✅'
                    : 'Not uploaded',
              ),
            ],
          ),

          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Checkbox(
                  value: appState.empTermsAccepted,
                  activeColor: AppColors.primary,
                  onChanged: (value) =>
                      appState.empTermsAccepted = value ?? false,
                ),
                const Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Text(
                      'I confirm the information provided is accurate and I accept the Terms & Conditions.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ============================================================
  // STEP 5 — PAYMENT (placeholder)
  // ============================================================

  Widget _buildPaymentStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _stepHeader(
            title: 'Payment',
            subtitle: 'Registration fee: TZS 150,000',
            icon: Icons.payments_outlined,
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.orangeBg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Payment will be processed later.',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Your registration will be submitted and you can complete payment later.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.muted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ============================================================
  // STEP 6 — DONE (unused in current flow; kept for PageView parity)
  // ============================================================

  Widget _buildDoneStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 40),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.successBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 40,
              color: AppColors.success,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Registration Complete!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your registration has been received. You can now access the GRMS platform.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                final appState = Provider.of<AppState>(context, listen: false);
                appState.setEmployerRegistrationComplete(true);
                appState.navigateTo('employerDashboard');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: const Text(
                'Go to Home',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // NAVIGATION BUTTONS
  // ============================================================

  Widget _buildNavigationButtons() {
    final isLastStep = _currentStep == _totalSteps;
    final isFirstStep = _currentStep == 1;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_submitError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _submitError!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ),
          Row(
            children: [
              if (!isFirstStep)
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSubmitting
                        ? null
                        : () {
                            setState(() => _currentStep--);
                            _pageController.previousPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.text,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Back',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              if (!isFirstStep) const SizedBox(width: 10),
              Expanded(
                flex: isFirstStep ? 1 : 1,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : () => _handleNext(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _currentStep == 4
                        ? AppColors.orange
                        : AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _currentStep == 4
                                  ? 'Continue to Payment'
                                  : (isLastStep ? 'Finish' : 'Continue'),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_rounded, size: 16),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HANDLE NEXT — REAL API CALLS
  // ============================================================

  Future<void> _handleNext() async {
    setState(() => _submitError = null);
    final appState = Provider.of<AppState>(context, listen: false);

    try {
      // Step 1 – Register type
      if (_currentStep == 1) {
        if (_registrationType.isEmpty) {
          throw Exception('Registration type is required.');
        }

        final result = await ApiService.registerEmployer(
          type: _registrationType,
        );
        if (result['success']) {
          appState.empRegistrationType = _registrationType;
        } else {
          appState.empRegistrationType = _registrationType;
        }
      }
      // Step 2 – Save details
      else if (_currentStep == 2) {
        await _saveDetails();
      }
      // Step 3 – Documents: a supporting document is required for all types.
      else if (_currentStep == 3) {
        if (_businessLicenseDocId.trim().isEmpty) {
          throw Exception(
            'Please upload your business license or company document before continuing.',
          );
        }
      }
      // Step 4 – Review: submit
      else if (_currentStep == 4) {
        if (!appState.empTermsAccepted) {
          throw Exception('Please accept the Terms & Conditions to proceed');
        }

        final result = await ApiService.submitEmployerRegistration(
          termsAccepted: appState.empTermsAccepted,
          privacyAccepted: true,
        );
        if (result['success']) {
          appState.setEmployerRegistrationComplete(true);
          appState.navigateTo('subscription');
          return;
        } else {
          throw Exception(result['message'] ?? 'Failed to submit registration');
        }
      }
      if (_currentStep < _totalSteps) {
        setState(() => _currentStep++);
        await _pageController.nextPage(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
        appState.employerWizardStep = _currentStep;
      }
    } catch (e) {
      final message = e.toString().replaceFirst('Exception: ', '');
      if (mounted) {
        setState(() => _submitError = message);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red),
        );
      }
    }
  }
}
