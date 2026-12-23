import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class RegistrationWizardScreen extends StatefulWidget {
  const RegistrationWizardScreen({super.key});

  @override
  State<RegistrationWizardScreen> createState() =>
      _RegistrationWizardScreenState();
}

class _RegistrationWizardScreenState extends State<RegistrationWizardScreen> {
  List<Map<String, dynamic>> _countries = [];
  List<Map<String, dynamic>> _firearms = [];
  List<Map<String, dynamic>> _skillsList = [];
  String _selectedCountryId = '';
  bool _isLoadingCountries = true;
  bool _isLoadingFirearms = false;
  bool _isLoadingSkills = true;

  bool _isSaving = false;
  bool _isPicking = false;
  String _policeClearancePath = '';

  // ============================================================
  // LIFECYCLE
  // ============================================================
  @override
  void initState() {
    super.initState();
    _fetchCountries();
    _fetchFirearms();
    _fetchSkills();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final appState = Provider.of<AppState>(context, listen: false);
      if (appState.regEmail.isEmpty || appState.regPhone.isEmpty) {
        _fetchUserInfo(appState);
      } else {
        _loadProfile();
      }
    });
  }

  // ============================================================
  // DATA LOADING
  // ============================================================
  Future<void> _loadProfile() async {
    final result = await ApiService.getEmployeeProfile();
    if (!mounted) return;
    if (result['success']) {
      final data = result['data'];
      final appState = Provider.of<AppState>(context, listen: false);

      appState.regFullName = data['personal_info']?['full_name'] ?? '';
      appState.regGender = data['personal_info']?['gender'] ?? '';
      appState.regDob = data['personal_info']?['date_of_birth'] ?? '';
      appState.regPhone = data['personal_info']?['phone'] ?? appState.regPhone;
      appState.regEmail = data['personal_info']?['email'] ?? appState.regEmail;
      appState.regCountryId = data['personal_info']?['country_id'] ?? '';
      appState.regCountryName = data['personal_info']?['country_name'] ?? '';
      appState.regRegion = data['personal_info']?['region_name'] ?? '';
      appState.regAddress = data['personal_info']?['physical_address'] ?? '';
      appState.regYearsOfExperience =
          int.tryParse(data['personal_info']?['years_of_experience']?.toString() ?? '') ??
          0;
      appState.regPhotoPath =
          data['personal_info']?['profile_photo_document_id'] ?? '';

      appState.regIdType = data['identification']?['id_type'] ?? 'NIDA';
      appState.regIdNumber =
          data['identification']?['id_number'] ??
          data['identification']?['nida_number'] ??
          '';
      appState.regIdFrontImage =
          data['identification']?['id_front_image'] ??
          data['identification']?['nida_front_image'] ??
          '';
      appState.regHasPermit = data['permit_info']?['has_permit'] ?? false;
      appState.regPermitNumber = data['permit_info']?['permit_number'] ?? '';
      appState.regPermitExpiryDate =
          data['permit_info']?['permit_expiry_date'] ?? '';
      appState.regPermitImage = data['permit_info']?['permit_image'] ?? '';
      final firearmIds = data['permit_info']?['firearm_ids'];
      if (firearmIds is List) {
        appState.regSelectedFirearmIds = firearmIds
            .map((id) => id.toString())
            .toList();
      }

      if (appState.regCountryId.isNotEmpty) {
        _selectedCountryId = appState.regCountryId;
      }

      setState(() {});
    }
  }

  Future<void> _fetchUserInfo(AppState appState) async {
    final result = await ApiService.getCurrentUser();
    if (result['success'] && mounted) {
      final user = result['user'];
      appState.regEmail = user['email'] ?? '';
      appState.regPhone = user['phone'] ?? '';
      setState(() {});
      _loadProfile();
    }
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
        Provider.of<AppState>(context, listen: false).regCountryId =
            _selectedCountryId;
        Provider.of<AppState>(context, listen: false).regCountryName =
            tz['name'] ?? '';
      }
    });
  }

  Future<void> _fetchFirearms() async {
    if (_isLoadingFirearms) return;
    setState(() => _isLoadingFirearms = true);
    final firearms = await ApiService.getFirearms();
    if (!mounted) return;
    setState(() {
      _firearms = firearms;
      _isLoadingFirearms = false;
    });
  }

  Future<void> _fetchSkills() async {
    final skills = await ApiService.getSkills();
    if (!mounted) return;
    setState(() {
      _skillsList = skills;
      _isLoadingSkills = false;
    });
  }

  // ============================================================
  // FILE PICKING
  // ============================================================
  Future<void> _pickProfilePhoto(AppState appState) async {
    try {
      final pick = await ApiService.pickAndUpload(
        allowedExtensions: const ['jpg', 'jpeg', 'png'],
      );
      if (pick['success'] != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(pick['message'] ?? 'Upload failed')),
          );
        }
        return;
      }
      if (mounted) {
        setState(() => appState.regPhotoPath = pick['url'] as String);
      }
    } catch (e, stackTrace) {
      debugPrint('Profile photo picker error: $e');
      debugPrint('$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to select profile photo: $e')),
        );
      }
    }
  }

  Future<void> _pickFiles({
    required bool allowMultiple,
    required List<String> allowedExtensions,
    required Function(List<String>) onFilesPicked,
  }) async {
    if (_isPicking) return;
    _isPicking = true;

    try {
      final pick = await ApiService.pickAndUpload(
        allowMultiple: allowMultiple,
        allowedExtensions: allowedExtensions
            .map((e) => e.trim().toLowerCase())
            .toList(),
      );
      if (pick['success'] != true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(pick['message'] ?? 'Upload failed')),
          );
        }
        return;
      }
      if (mounted) {
        onFilesPicked(List<String>.from(pick['urls'] as List));
      }
    } on PlatformException catch (e, stackTrace) {
      debugPrint('File selector platform error: $e');
      debugPrint('$stackTrace');

      final isNoPickerAvailable =
          e.code == 'ActivityNotFoundException' ||
          (e.message?.contains('ActivityNotFoundException') ?? false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isNoPickerAvailable
                  ? 'No file manager app found on this device. Please '
                        'install or enable a Files app and try again.'
                  : 'Unable to select file: ${e.message ?? e.code}',
            ),
          ),
        );
      }
    } catch (e, stackTrace) {
      debugPrint('File selector error: $e');
      debugPrint('$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Unable to select file: $e')));
      }
    } finally {
      _isPicking = false;
    }
  }

  Future<void> _pickPermitImage(AppState appState) async {
    if (_isPicking) return;
    _isPicking = true;
    try {
      final pick = await ApiService.pickAndUpload(
        allowMultiple: false,
        allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
      );
      if (pick['success'] != true) {
        final message = pick['message']?.toString() ?? 'Upload failed';
        if (message != 'No file selected' && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
        return;
      }

      final uploadedUrl = pick['url']?.toString() ?? '';
      if (uploadedUrl.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Upload completed without a file URL.')),
          );
        }
        return;
      }
      if (mounted) {
        setState(() => appState.regPermitImage = uploadedUrl);
      }
    } catch (e, stackTrace) {
      debugPrint('Permit image upload failed: $e');
      debugPrint('$stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to upload permit image: $e')),
        );
      }
    } finally {
      _isPicking = false;
    }
  }

  // ============================================================
  // UI HELPERS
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
  // NUMBERED STEP TRACK (with labels + filled progress line)
  // ============================================================
  Widget _buildStepTrack(int currentStep) {
    const labels = [
      'Personal',
      'ID',
      'Permit',
      'Skills',
      'Docs',
      'Review',
    ];
    const double circleSize = 30;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      color: Colors.white,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(labels.length * 2 - 1, (index) {
          // Connector line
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

          // Step circle + label
          final stepNum = (index ~/ 2) + 1;
          final isDone = stepNum < currentStep;
          final isCurrent = stepNum == currentStep;
          final filled = isDone || isCurrent;

          return SizedBox(
            width: 48,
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
  // AVATAR PICKER
  // ============================================================
  Widget _buildAvatarPicker(AppState appState) {
    final hasPhoto =
        appState.regPhotoPath.isNotEmpty &&
        appState.regPhotoPath != 'profile_ahmed.jpg';
    final isNetwork = hasPhoto && appState.regPhotoPath.startsWith('http');

    return Center(
      child: GestureDetector(
        onTap: () => _pickProfilePhoto(appState),
        child: Stack(
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.08),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.28),
                  width: 2,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: isNetwork
                  ? Image.network(
                      appState.regPhotoPath,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.person_rounded,
                        size: 46,
                        color: AppColors.primary,
                      ),
                    )
                  : const Icon(
                      Icons.person_rounded,
                      size: 46,
                      color: AppColors.primary,
                    ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 15,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // UPLOADED FILE ITEM + UPLOAD BOX
  // ============================================================
  Widget _buildUploadedFileItem(String filePath, VoidCallback onRemove) {
    if (filePath.isEmpty) return const SizedBox();

    final String fileName = filePath.split('/').last.split('\\').last;
    String fileSizeStr = '';

    try {
      final file = File(filePath);
      if (file.existsSync()) {
        final bytes = file.lengthSync();
        final mb = bytes / (1024 * 1024);
        fileSizeStr = '${mb.toStringAsFixed(2)} MB';
      }
    } catch (_) {}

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
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  fileSizeStr.isNotEmpty
                      ? 'Uploaded • $fileSizeStr'
                      : 'Uploaded',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.faint,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(
              Icons.remove_red_eye_rounded,
              color: AppColors.teal,
              size: 18,
            ),
            onPressed: () => _openUploadedFile(filePath),
          ),
          const SizedBox(width: 2),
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

  Future<void> _openUploadedFile(String filePath) async {
    try {
      final uri = Uri.tryParse(filePath);
      if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
        final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!opened && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open the uploaded file.')),
          );
        }
        return;
      }

      final result = await OpenFilex.open(filePath);
      if (result.type != ResultType.done && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open the uploaded file: $e')),
        );
      }
    }
  }

  Widget _buildUploadBox(String title, String subtitle) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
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
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.faint,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.add_rounded, color: AppColors.primary, size: 20),
        ],
      ),
    );
  }

  // ============================================================
  // STEP 1 — PERSONAL DETAILS
  // ============================================================
  Widget _buildStep1(AppState appState) {
    final hasPhoto =
        appState.regPhotoPath.isNotEmpty &&
        appState.regPhotoPath != 'profile_ahmed.jpg';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          title: "Let's get started",
          subtitle:
              'Tell us a bit about yourself to begin your recruitment profile.',
          icon: Icons.person_outline_rounded,
        ),

        // Avatar picker
        _buildAvatarPicker(appState),
        const SizedBox(height: 10),
        Center(
          child: Text(
            hasPhoto
                ? 'Tap avatar to change photo'
                : 'Tap to upload your photo',
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ),
        if (hasPhoto)
          Center(
            child: TextButton(
              onPressed: () => setState(() => appState.regPhotoPath = ''),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Remove photo',
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        const SizedBox(height: 16),

        // BASIC INFO
        _buildSection(
          title: 'Basic Info',
          children: [
            _fieldLabel('Full name'),
            TextFormField(
              key: ValueKey('full_name_${appState.regFullName}'),
              initialValue: appState.regFullName,
              onChanged: (v) => appState.regFullName = v,
              decoration: _fieldDecoration(hint: 'e.g., Ahmed Hassan'),
            ),
            const SizedBox(height: 14),

            _fieldLabel('Gender'),
            Row(
              children: ['Male', 'Female', 'Other'].map((g) {
                final selected = appState.regGender == g;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => appState.regGender = g),
                    child: Container(
                      margin: EdgeInsets.only(right: g == 'Other' ? 0 : 8),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                          width: 1.4,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        g,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppColors.text,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            _fieldLabel('Date of Birth'),
            TextFormField(
              readOnly: true,
              controller: TextEditingController(text: appState.regDob),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime(1995, 1, 1),
                  firstDate: DateTime(1950),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setState(() {
                    appState.regDob =
                        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                  });
                }
              },
              decoration: _fieldDecoration(
                hint: 'YYYY-MM-DD',
                suffix: const Icon(
                  Icons.calendar_today_rounded,
                  size: 18,
                  color: AppColors.muted,
                ),
              ),
            ),
            const SizedBox(height: 14),
            _fieldLabel('Years of Experience'),
            TextFormField(
              key: ValueKey('years_of_experience_${appState.regYearsOfExperience}'),
              initialValue: appState.regYearsOfExperience == 0
                  ? ''
                  : appState.regYearsOfExperience.toString(),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: (value) => appState.regYearsOfExperience =
                  int.tryParse(value) ?? 0,
              decoration: _fieldDecoration(hint: 'Enter years of experience'),
            ),
          ],
        ),

        // CONTACT
        _buildSection(
          title: 'Contact',
          children: [
            _fieldLabel('Phone number'),
            TextFormField(
              key: ValueKey('phone_${appState.regPhone}'),
              initialValue: appState.regPhone,
              onChanged: (v) => appState.regPhone = v,
              keyboardType: TextInputType.phone,
              decoration: _fieldDecoration(hint: '+255 7XX XXX XXX'),
            ),
            const SizedBox(height: 14),
            _fieldLabel('Email address'),
            TextFormField(
              key: ValueKey('email_${appState.regEmail}'),
              initialValue: appState.regEmail,
              onChanged: (v) => appState.regEmail = v,
              keyboardType: TextInputType.emailAddress,
              decoration: _fieldDecoration(hint: 'you@example.com'),
            ),
          ],
        ),

        // LOCATION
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
                : RawAutocomplete<Map<String, dynamic>>(
                    optionsBuilder: (TextEditingValue textEditingValue) {
                      final input = textEditingValue.text.toLowerCase().trim();
                      if (input.isEmpty) return _countries;
                      return _countries.where((country) {
                        final name = (country['name'] ?? '')
                            .toString()
                            .toLowerCase();
                        final iso = (country['iso_code_2'] ?? '')
                            .toString()
                            .toLowerCase();
                        return name.contains(input) || iso.contains(input);
                      }).toList();
                    },
                    displayStringForOption: (country) => country['name'] ?? '',
                    fieldViewBuilder:
                        (
                          context,
                          textEditingController,
                          focusNode,
                          onFieldSubmitted,
                        ) {
                          if (_selectedCountryId.isNotEmpty) {
                            final selectedCountry = _countries.firstWhere(
                              (c) => c['id'] == _selectedCountryId,
                              orElse: () => {},
                            );
                            if (selectedCountry.isNotEmpty &&
                                textEditingController.text.isEmpty) {
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                textEditingController.text =
                                    selectedCountry['name'] ?? '';
                              });
                            }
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
                            onChanged: (value) {
                              if (value.isEmpty) {
                                setState(() {
                                  _selectedCountryId = '';
                                  appState.regCountryId = '';
                                  appState.regCountryName = '';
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
                                    child: Text(
                                      '$name ($iso)',
                                      style: const TextStyle(fontSize: 13.5),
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
                        appState.regCountryId = id;
                        appState.regCountryName = name;
                      });
                    },
                  ),
            const SizedBox(height: 14),
            _fieldLabel('Region'),
            TextFormField(
              key: ValueKey('region_${appState.regRegion}'),
              initialValue: appState.regRegion,
              onChanged: (v) => appState.regRegion = v,
              decoration: _fieldDecoration(hint: 'e.g., Dar es Salaam'),
            ),
            const SizedBox(height: 14),
            _fieldLabel('Physical Address'),
            TextFormField(
              key: ValueKey('address_${appState.regAddress}'),
              initialValue: appState.regAddress,
              onChanged: (v) => appState.regAddress = v,
              decoration: _fieldDecoration(hint: 'e.g., Nyerere Rd, Dar'),
            ),
          ],
        ),

        const SizedBox(height: 8),
      ],
    );
  }

  // ============================================================
  // STEP 2 — IDENTIFICATION
  // ============================================================
  Widget _buildStep2(AppState appState) {
    final numberLabel = switch (appState.regIdType) {
      'Passport' => 'Passport Number',
      'Voter ID' => 'Voter ID Number',
      _ => 'NIDA Number',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          title: 'Identification',
          subtitle: 'Choose an ID type and enter its number to continue.',
          icon: Icons.badge_outlined,
        ),

        _buildSection(
          title: 'Identification Details',
          children: [
            _fieldLabel('ID Type'),
            Row(
              children: ['NIDA', 'Passport', 'Voter ID'].map((type) {
                final selected = appState.regIdType == type;
                return Expanded(
                  child: GestureDetector(
                    key: ValueKey('id_type_$type'),
                    onTap: () => setState(() => appState.regIdType = type),
                    child: Container(
                      margin: EdgeInsets.only(
                        right: type == 'Voter ID' ? 0 : 8,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : AppColors.border,
                          width: 1.4,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        type,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AppColors.text,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            _fieldLabel(numberLabel),
            TextFormField(
              key: ValueKey('id_number_${appState.regIdType}'),
              initialValue: appState.regIdNumber,
              onChanged: (v) => appState.regIdNumber = v,
              decoration: _fieldDecoration(hint: 'Enter your $numberLabel'),
            ),
          ],
        ),

        _buildSection(
          title: 'ID Front Image',
          children: [
            _fieldLabel('Upload ID Front Image'),
            GestureDetector(
              onTap: () => _pickFiles(
                allowMultiple: false,
                allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                onFilesPicked: (paths) =>
                    setState(() => appState.regIdFrontImage = paths.first),
              ),
              child: _buildUploadBox(
                'Upload ID Front Image',
                'PDF, JPG up to 10MB',
              ),
            ),
            if (appState.regIdFrontImage.isNotEmpty)
              _buildUploadedFileItem(
                appState.regIdFrontImage,
                () => setState(() => appState.regIdFrontImage = ''),
              ),
          ],
        ),

        const SizedBox(height: 8),
      ],
    );
  }

  // ============================================================
  // STEP 3 — SECURITY PERMIT
  // ============================================================
  Widget _buildStep3(AppState appState, {Key? key}) {
    return Container(
      key: key,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Certificate of Competency',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Text('Do you have a Certificate of Competency?'),
          RadioListTile<bool>(
            title: const Text('Yes'),
            value: true,
            groupValue: appState.regHasPermit,
            onChanged: (v) {
              setState(() => appState.regHasPermit = v ?? false);
              if (v == true && _firearms.isEmpty) {
                _fetchFirearms();
              }
            },
          ),
          RadioListTile<bool>(
            title: const Text('No'),
            value: false,
            groupValue: appState.regHasPermit,
            onChanged: (v) => setState(() {
              appState.regHasPermit = v ?? false;
              if (!appState.regHasPermit) {
                appState.regPermitNumber = '';
                appState.regPermitExpiryDate = '';
                appState.regPermitImage = '';
              }
            }),
          ),
          if (appState.regHasPermit) ...[
            const SizedBox(height: 12),
            TextFormField(
              key: ValueKey('certificate_${appState.regPermitNumber}'),
              initialValue: appState.regPermitNumber,
              decoration: const InputDecoration(
                labelText: 'Certificate Number',
                hintText: 'Enter your certificate number',
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => appState.regPermitNumber = v,
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: ValueKey('certificate_expiry_${appState.regPermitExpiryDate}'),
              readOnly: true,
              controller: TextEditingController(text: appState.regPermitExpiryDate),
              decoration: const InputDecoration(
                labelText: 'Expiry Date',
                hintText: 'YYYY-MM-DD',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today_rounded),
              ),
              onTap: () async {
                final today = DateTime.now();
                final initial = DateTime(today.year + 5, today.month, today.day);
                final picked = await showDatePicker(
                  context: context,
                  initialDate: initial,
                  firstDate: DateTime(today.year - 20),
                  lastDate: DateTime(today.year + 30),
                );
                if (picked != null) {
                  setState(() {
                    appState.regPermitExpiryDate =
                        '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                  });
                }
              },
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () => _pickPermitImage(appState),
              child: _buildUploadBox(
                'Tap to upload Certificate Image (Optional)',
                'PDF, JPG, PNG up to 10MB',
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: 5),
              child: Text(
                'You can continue without uploading a permit image.',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ),
            if (appState.regPermitImage.isNotEmpty)
              _buildUploadedFileItem(
                appState.regPermitImage,
                () => setState(() => appState.regPermitImage = ''),
              ),
            const SizedBox(height: 18),
            const Text(
              'Firearms you are trained to manage',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (_isLoadingFirearms)
              const Center(child: CircularProgressIndicator())
            else if (_firearms.isEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'No firearms are currently available.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  TextButton.icon(
                    onPressed: _fetchFirearms,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry loading firearms'),
                  ),
                ],
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _firearms.map((firearm) {
                  final id = (firearm['id'] ?? firearm['firearm_id'] ?? '')
                      .toString();
                  final name = (firearm['name'] ??
                          firearm['firearm_name'] ??
                          firearm['label'] ??
                          'Firearm')
                      .toString();
                  final selected =
                      appState.regSelectedFirearmIds.contains(id);
                  return FilterChip(
                    label: Text(name),
                    selected: selected,
                    onSelected: id.isEmpty
                        ? null
                        : (value) => setState(() {
                            if (value) {
                              appState.regSelectedFirearmIds.add(id);
                            } else {
                              appState.regSelectedFirearmIds.remove(id);
                            }
                          }),
                  );
                }).toList(),
              ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // STEP 4 — SKILLS & EXPERTISE (OPTIONAL)
  // ============================================================
  Widget _buildStep4(AppState appState) {
    final skillsByCategory = <String, List<Map<String, dynamic>>>{};
    for (final skill in _skillsList) {
      final category = (skill['category'] ?? 'Other').toString().trim();
      skillsByCategory.putIfAbsent(
        category.isEmpty ? 'Other' : category,
        () => [],
      ).add(skill);
    }
    final selectedFirearms = _firearms.where((firearm) {
      final id = (firearm['id'] ?? firearm['firearm_id'] ?? '').toString();
      return appState.regSelectedFirearmIds.contains(id);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          title: 'Skills & Expertise — Optional',
          subtitle:
              'Select the skills that describe your experience. This step is optional but highly recommended.',
          icon: Icons.workspace_premium_outlined,
        ),
        _buildSection(
          title: 'Firearms Skills (from Permit Step)',
          children: [
            if (_isLoadingFirearms)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (appState.regSelectedFirearmIds.isEmpty)
              const Text(
                'No firearms selected in Permit Step.',
                style: TextStyle(color: AppColors.muted),
              )
            else if (selectedFirearms.isEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Could not load the selected firearm names.',
                    style: TextStyle(color: AppColors.muted),
                  ),
                  TextButton.icon(
                    onPressed: _fetchFirearms,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry loading firearms'),
                  ),
                ],
              )
            else
              ...selectedFirearms.map((firearm) {
                final name = (firearm['name'] ??
                        firearm['firearm_name'] ??
                        firearm['label'] ??
                        'Firearm')
                    .toString();
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 19,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
        if (_isLoadingSkills)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_skillsList.isEmpty)
          const Text(
            'No skills are currently available. You can continue without selecting skills.',
            style: TextStyle(color: AppColors.muted),
          )
        else
          ...skillsByCategory.entries.map((entry) {
            return _buildSection(
              title: entry.key,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: entry.value.map((skill) {
                    final id = (skill['id'] ?? '').toString();
                    final name = (skill['name'] ?? 'Skill').toString();
                    return FilterChip(
                      label: Text(name),
                      selected: appState.regSelectedSkillIds.contains(id),
                      onSelected: id.isEmpty
                          ? null
                          : (selected) => setState(() {
                              if (selected) {
                                if (!appState.regSelectedSkillIds.contains(id)) {
                                  appState.regSelectedSkillIds.add(id);
                                }
                              } else {
                                appState.regSelectedSkillIds.remove(id);
                              }
                            }),
                    );
                  }).toList(),
                ),
              ],
            );
          }),
      ],
    );
  }

  // STEP 5 — DOCUMENTS
  // ============================================================
  Widget _buildStep5(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          title: 'Documents',
          subtitle:
              'Upload your CV, academic certificates and security training certificates.',
          icon: Icons.folder_outlined,
        ),

        _buildSection(
          title: 'Curriculum Vitae',
          children: [
            GestureDetector(
              onTap: () => _pickFiles(
                allowMultiple: false,
                allowedExtensions: ['pdf', 'doc', 'docx'],
                onFilesPicked: (paths) =>
                    setState(() => appState.regCvFile = paths.first),
              ),
              child: _buildUploadBox(
                'Tap to upload CV',
                'PDF, DOCX up to 10MB',
              ),
            ),
            if (appState.regCvFile.isNotEmpty &&
                appState.regCvFile != 'cv_ahmed_hassan.pdf')
              _buildUploadedFileItem(
                appState.regCvFile,
                () => setState(() => appState.regCvFile = ''),
              ),
          ],
        ),

        _buildSection(
          title: 'Academic Certificates',
          children: [
            GestureDetector(
              onTap: () => _pickFiles(
                allowMultiple: true,
                allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                onFilesPicked: (paths) =>
                    setState(() => appState.regAcademicCerts.addAll(paths)),
              ),
              child: _buildUploadBox(
                'Add certificate files',
                'PDF, JPG up to 10MB',
              ),
            ),
            ...appState.regAcademicCerts
                .where((path) => path != 'secondary_cert.pdf')
                .map(
                  (path) => _buildUploadedFileItem(
                    path,
                    () =>
                        setState(() => appState.regAcademicCerts.remove(path)),
                  ),
                ),
          ],
        ),

        _buildSection(
          title: 'Police Clearance Certificate (Optional)',
          children: [
            GestureDetector(
              onTap: () => _pickFiles(
                allowMultiple: false,
                allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                onFilesPicked: (paths) =>
                    setState(() => _policeClearancePath = paths.first),
              ),
              child: _buildUploadBox(
                'Upload Police Clearance Certificate',
                'PDF, JPG up to 10MB',
              ),
            ),
            if (_policeClearancePath.isNotEmpty)
              _buildUploadedFileItem(
                _policeClearancePath,
                () => setState(() => _policeClearancePath = ''),
              ),
          ],
        ),

        _buildSection(
          title: 'Security Training Certs',
          children: [
            GestureDetector(
              onTap: () => _pickFiles(
                allowMultiple: true,
                allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
                onFilesPicked: (paths) =>
                    setState(() => appState.regTradeCerts.addAll(paths)),
              ),
              child: _buildUploadBox(
                'Add security training certificates',
                'PDF, JPG up to 10MB',
              ),
            ),
            ...appState.regTradeCerts
                .where((path) => path != 'veta_driving_cert.pdf')
                .map(
                  (path) => _buildUploadedFileItem(
                    path,
                    () => setState(() => appState.regTradeCerts.remove(path)),
                  ),
                ),
          ],
        ),

        const SizedBox(height: 8),
      ],
    );
  }

  // ============================================================
  // STEP 6 — REVIEW & SUBMIT
  // ============================================================
  Widget _buildStep6(AppState appState) {
    Widget infoRow(String label, String value) {
      if (value.isEmpty) value = 'Not provided';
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
                value,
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

    Widget editLink(int editStep) {
      return GestureDetector(
        onTap: () async => appState.setWizardStep(editStep),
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

    String getCountryName() {
      if (appState.regCountryName.isNotEmpty) return appState.regCountryName;
      if (appState.regCountryId.isNotEmpty) {
        final country = _countries.firstWhere(
          (c) => c['id'] == appState.regCountryId,
          orElse: () => {},
        );
        return country['name'] ?? 'Not selected';
      }
      return 'Not selected';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _stepHeader(
          title: 'Review & Submit',
          subtitle: 'Verify all information before proceeding to payment.',
          icon: Icons.check_circle_outline_rounded,
        ),

        _buildSection(
          title: 'Personal Details',
          trailing: editLink(1),
          children: [
            infoRow('Full name', appState.regFullName),
            infoRow('Gender', appState.regGender),
            infoRow('Date of birth', appState.regDob),
            infoRow('Phone', appState.regPhone),
            infoRow('Email', appState.regEmail),
            infoRow('Country', getCountryName()),
            infoRow('Region', appState.regRegion),
            infoRow('Address', appState.regAddress),
          ],
        ),

        _buildSection(
          title: 'Identification Details',
          trailing: editLink(2),
          children: [
            infoRow('ID type', appState.regIdType),
            infoRow(
              appState.regIdType == 'Passport'
                  ? 'Passport Number'
                  : appState.regIdType == 'Voter ID'
                  ? 'Voter ID Number'
                  : 'NIDA Number',
              appState.regIdNumber,
            ),
            infoRow(
              'ID front image',
              appState.regIdFrontImage.isNotEmpty
                  ? 'Uploaded ✅'
                  : 'Not uploaded',
            ),
          ],
        ),

        _buildSection(
          title: 'Security Permit',
          trailing: editLink(3),
          children: [
            infoRow(
              'Permit',
              appState.regHasPermit
                  ? 'Yes — ${appState.regPermitNumber}'
                  : 'No permit',
            ),
          ],
        ),

        _buildSection(
          title: 'Skills & Expertise',
          trailing: editLink(4),
          children: [
            infoRow(
              'Selected skills',
              appState.regSelectedSkillIds.isEmpty
                  ? 'None'
                  : appState.regSelectedSkillIds
                      .map((id) {
                        final skill = _skillsList.firstWhere(
                          (item) => item['id']?.toString() == id,
                          orElse: () => <String, dynamic>{},
                        );
                        return (skill['name'] ?? id).toString();
                      })
                      .join(', '),
            ),
          ],
        ),

        _buildSection(
          title: 'Documents',
          trailing: editLink(5),
          children: [
            infoRow(
              'CV',
              appState.regCvFile.isNotEmpty ? 'Uploaded ✅' : 'Not uploaded ❌',
            ),
            infoRow(
              'Academic certificates',
              appState.regAcademicCerts.isNotEmpty
                  ? '${appState.regAcademicCerts.length} uploaded'
                  : 'None',
            ),
            infoRow(
              'Security training certs',
              appState.regTradeCerts.isNotEmpty
                  ? '${appState.regTradeCerts.length} uploaded'
                  : 'None',
            ),
          ],
        ),

        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: appState.regTermsAccepted,
                activeColor: AppColors.primary,
                onChanged: (v) =>
                    setState(() => appState.regTermsAccepted = v ?? true),
              ),
              const Expanded(
                child: Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'I confirm the information provided is accurate and I accept the Terms & Conditions and Privacy Policy.',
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
      ],
    );
  }

  // ============================================================
  // BUILD
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final step = appState.wizardStep;

    Widget bodyContent;
    switch (step) {
      case 1:
        bodyContent = _buildStep1(appState);
        break;
      case 2:
        bodyContent = _buildStep2(appState);
        break;
      case 3:
        bodyContent = _buildStep3(
          appState,
          key: ValueKey('step3_${appState.wizardStep}'),
        );
        break;
      case 4:
        bodyContent = _buildStep4(appState);
        break;
      case 5:
        bodyContent = _buildStep5(appState);
        break;
      case 6:
      default:
        bodyContent = _buildStep6(appState);
        break;
    }

    final isReview = step == 6;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () async {
            if (step > 1) {
              await appState.prevWizardStep();
            } else {
              appState.navigateTo('welcome');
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
            _buildStepTrack(step),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: bodyContent,
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  OutlinedButton(
                    onPressed: () => appState.navigateTo('welcome'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      side: const BorderSide(color: AppColors.border),
                    ),
                    child: const Text(
                      'Save & Later',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        if (_isSaving) return;
                        setState(() => _isSaving = true);

                        try {
                          // STEP 1: PERSONAL DETAILS
                          if (step == 1) {
                            if (appState.regFullName.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter your full name.'),
                                ),
                              );
                              return;
                            }
                            if (appState.regGender.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please select your gender.'),
                                ),
                              );
                              return;
                            }
                            if (appState.regDob.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please select your date of birth.',
                                  ),
                                ),
                              );
                              return;
                            }
                            if (appState.regCountryId.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please select your country.'),
                                ),
                              );
                              return;
                            }
                            if (appState.regRegion.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter your region.'),
                                ),
                              );
                              return;
                            }
                            if (appState.regAddress.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter your address.'),
                                ),
                              );
                              return;
                            }

                            final result = await ApiService.savePersonalDetails(
                              fullName: appState.regFullName,
                              gender: appState.regGender,
                              dateOfBirth: appState.regDob,
                              phone: appState.regPhone,
                              email: appState.regEmail,
                              countryId: appState.regCountryId,
                              regionName: appState.regRegion,
                              physicalAddress: appState.regAddress,
                              yearsOfExperience: appState.regYearsOfExperience,
                              profilePhotoDocumentId:
                                  appState.regPhotoPath.isNotEmpty
                                  ? appState.regPhotoPath
                                  : null,
                            );

                            if (!mounted) return;

                            if (result['success']) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Personal details saved!'),
                                ),
                              );
                              await appState.nextWizardStep();
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ?? 'Failed to save.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }

                          // STEP 2: IDENTIFICATION
                          if (step == 2) {
                            if (appState.regIdType.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please select an ID type.'),
                                ),
                              );
                              return;
                            }
                            if (appState.regIdNumber.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please enter your ID number.'),
                                ),
                              );
                              return;
                            }

                            final result = await ApiService.saveIdentification(
                              idType: appState.regIdType,
                              idNumber: appState.regIdNumber.trim(),
                              idFrontImage: appState.regIdFrontImage.isNotEmpty
                                  ? appState.regIdFrontImage
                                  : null,
                            );

                            if (!mounted) return;

                            if (result['success']) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Identification details saved!',
                                  ),
                                ),
                              );
                              await appState.nextWizardStep();
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ?? 'Failed to save.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }

                          // STEP 3: SECURITY PERMIT
                          if (step == 3) {
                            if (appState.regHasPermit &&
                                appState.regPermitNumber.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Please enter your certificate number'),
                                ),
                              );
                              return;
                            }
                            final result = await ApiService.savePermit(
                              hasPermit: appState.regHasPermit,
                              firearmIds: appState.regSelectedFirearmIds,
                              permitNumber: appState.regHasPermit
                                  ? appState.regPermitNumber
                                  : null,
                              permitExpiryDate: appState.regHasPermit
                                  ? appState.regPermitExpiryDate
                                  : null,
                              permitImage: appState.regPermitImage,
                            );

                            if (!mounted) return;

                            if (result['success']) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Security permit saved!'),
                                ),
                              );
                              await appState.setWizardStep(4); // Skills
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ?? 'Failed to save.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }

                          // STEP 4: OPTIONAL SKILLS
                          if (step == 4) {
                            final uniqueSkillIds = appState
                                .regSelectedSkillIds
                                .toSet()
                                .toList();
                            if (uniqueSkillIds.isNotEmpty) {
                              final result = await ApiService.saveSkills(
                                skillIds: uniqueSkillIds,
                              );
                              if (!mounted) return;
                              if (result['success'] != true) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      result['message'] ?? 'Failed to save skills.',
                                    ),
                                  ),
                                );
                                return;
                              }
                            }
                            await appState.setWizardStep(5);
                            return;
                          }

                          // STEP 5: DOCUMENTS
                          if (step == 5) {
                            String? uploadedCvPath;
                            if (appState.regCvFile.isNotEmpty &&
                                appState.regCvFile != 'cv_ahmed_hassan.pdf') {
                              uploadedCvPath = appState.regCvFile;
                            }

                            final uploadedAcademicPaths = <String>[];
                            for (var cert in appState.regAcademicCerts) {
                              if (cert.isNotEmpty &&
                                  cert != 'secondary_cert.pdf') {
                                uploadedAcademicPaths.add(cert);
                              }
                            }

                            final uploadedTradePaths = <String>[];
                            for (var cert in appState.regTradeCerts) {
                              if (cert.isNotEmpty &&
                                  cert != 'veta_driving_cert.pdf') {
                                uploadedTradePaths.add(cert);
                              }
                            }

                            final result = await ApiService.saveDocuments(
                              cvFile: uploadedCvPath,
                              academicCerts: uploadedAcademicPaths,
                              tradeCerts: uploadedTradePaths,
                            );

                            if (!mounted) return;

                            if (result['success']) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Documents saved!'),
                                ),
                              );
                              await appState.nextWizardStep();
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result['message'] ??
                                        'Failed to save documents.',
                                  ),
                                ),
                              );
                            }
                            return;
                          }

                          // STEP 6: REVIEW & SUBMIT → SKIP PAYMENT
                          if (step == 6) {
                            if (!appState.regTermsAccepted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Please accept the Terms & Conditions to proceed.',
                                  ),
                                ),
                              );
                              return;
                            }
                            appState.isPaid = true;
                            appState.navigateTo('subscription');
                            return;
                          }

                          if (step < 6) {
                            await appState.nextWizardStep();
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('An error occurred: $e')),
                            );
                          }
                        } finally {
                          if (mounted) {
                            setState(() => _isSaving = false);
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isReview
                            ? AppColors.orange
                            : AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isReview ? 'Continue to Payment' : 'Continue',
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
            ),
          ],
        ),
      ),
    );
  }
}
