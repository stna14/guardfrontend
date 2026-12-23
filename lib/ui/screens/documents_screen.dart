import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  bool _isLoading = true;
  bool _isUploading = false;

  Map<String, dynamic>? _personalInfo;
  Map<String, dynamic>? _identification;
  List<String> _firearmNames = [];
  List<Map<String, dynamic>> _documents = [];

  // Verification summary from /employee/verification or /employer/verification
  Map<String, dynamic>? _verification;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // ============================================================
  // Load — role-aware
  // ============================================================
  Future<void> _loadData() async {
    if (mounted) setState(() => _isLoading = true);
    final appState = Provider.of<AppState>(context, listen: false);

    // ---------- EMPLOYER ----------
    if (appState.userRole == 'EMPLOYER') {
      // Refresh employer profile so empBusinessLicenseDocId is current
      await appState.loadEmployerProfile();

      // 🔽 NEW: fetch employer verification summary
      final verifResult = await ApiService.getEmployerVerification();
      if (verifResult['success'] == true && mounted) {
        setState(() => _verification = verifResult['data']);
      }

      if (!mounted) return;
      setState(() => _isLoading = false);
      return;
    }

    // ---------- EMPLOYEE (existing) ----------
    final result = await ApiService.getEmployeeProfile();
    if (!mounted) return;
    if (result['success']) {
      final data = result['data'];
      final identification = Map<String, dynamic>.from(
        data['identification'] is Map ? data['identification'] as Map : {},
      );
      final permitInfo = Map<String, dynamic>.from(
        data['permit_info'] is Map
            ? data['permit_info'] as Map
            : data['permit'] is Map
            ? data['permit'] as Map
            : {},
      );
      final firearmRows = _asMapList(
        data['guard_user_firearms'] ??
            permitInfo['guard_user_firearms'] ??
            permitInfo['firearms'],
      );
      final firearmNames = firearmRows
          .map(_firearmName)
          .where((name) => name.isNotEmpty)
          .toList();
      final firearmIds = permitInfo['firearm_ids'];
      final selectedFirearmIds = firearmIds is List
          ? firearmIds.map((id) => id.toString()).toList()
          : firearmRows
                .map(_firearmId)
                .where((id) => id.isNotEmpty)
                .toList();

      if (firearmNames.isEmpty && selectedFirearmIds.isNotEmpty) {
        final availableFirearms = await ApiService.getFirearms();
        final selectedIds = selectedFirearmIds.toSet();
        firearmNames.addAll(
          availableFirearms
              .where(
                (firearm) => selectedIds.contains(_firearmId(firearm)),
              )
              .map(_firearmName)
              .where((name) => name.isNotEmpty),
        );
      }
      if (!mounted) return;

      appState.regHasPermit = permitInfo['has_permit'] == true;
      appState.regPermitNumber =
          (permitInfo['permit_number'] ?? '').toString();
      appState.regPermitExpiryDate =
          (permitInfo['permit_expiry_date'] ?? '').toString();
      appState.regPermitImage = (permitInfo['permit_image'] ?? '').toString();
      appState.regSelectedFirearmIds = selectedFirearmIds;

      setState(() {
        _personalInfo = data['personal_info'];
        _identification = identification;
        _firearmNames = firearmNames.toSet().toList();
        _documents = List<Map<String, dynamic>>.from(data['documents'] ?? []);
      });
    }

    // Fetch employee verification summary
    final verifResult = await ApiService.getMyVerification();
    if (verifResult['success'] == true && mounted) {
      setState(() => _verification = verifResult['data']);
    }

    if (mounted) setState(() => _isLoading = false);
  }

  List<Map<String, dynamic>> _asMapList(dynamic value) {
    if (value is! List) return [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  String _firearmName(Map<String, dynamic> row) {
    final nested = row['firearm'];
    if (nested is Map) {
      final name = nested['name'] ?? nested['firearm_name'];
      if (name != null && name.toString().trim().isNotEmpty) {
        return name.toString().trim();
      }
    }
    return (row['firearm_name'] ?? row['name'] ?? row['label'] ?? '')
        .toString()
        .trim();
  }

  String _firearmId(Map<String, dynamic> row) {
    final nested = row['firearm'];
    final id = row['firearm_id'] ??
        row['id'] ??
        (nested is Map ? nested['id'] ?? nested['firearm_id'] : null);
    return id?.toString() ?? '';
  }

  // ============================================================
  // Build the list of document entries
  // ============================================================
  List<Map<String, dynamic>> _buildDocumentList() {
    final appState = Provider.of<AppState>(context, listen: false);

    // ---------- EMPLOYER ----------
    if (appState.userRole == 'EMPLOYER') {
      final list = <Map<String, dynamic>>[];
      final license = appState.empBusinessLicenseDocId;
      if (license.isNotEmpty) {
        list.add({
          'label': 'Agency License',
          'type': 'business_license',
          'filePath': license,
          'fileName': _getFileName(license),
        });
      }
      return list;
    }

    // ---------- EMPLOYEE ----------
    final list = <Map<String, dynamic>>[];

    // 1. Profile photo
    final profilePhoto = _personalInfo?['profile_photo_document_id'];
    if (profilePhoto != null && profilePhoto.toString().isNotEmpty) {
      list.add({
        'label': 'Profile Photo',
        'type': 'profile_photo',
        'filePath': profilePhoto.toString(),
        'fileName': _getFileName(profilePhoto.toString()),
      });
    }

    // 2. Generic identification front
    final idType = (_identification?['id_type'] ?? 'NIDA').toString();
    final idNumber = (_identification?['id_number'] ?? _identification?['nida_number'] ?? '').toString();
    final idFront = _identification?['id_front_image'] ?? _identification?['nida_front_image'] ?? '';
    if (_identification != null) {
      list.add({
        'label': 'Identification — Front',
        'type': 'identification_front',
        'idType': idType,
        'idNumber': idNumber,
        'filePath': idFront.toString(),
        'fileName': idFront.toString().isEmpty ? 'No identification image uploaded' : _getFileName(idFront.toString()),
      });
    }

    // NIDA may also have a back image.
    final idBack = idType.toUpperCase() == 'NIDA'
        ? (_identification?['id_back_image'] ??
              _identification?['nida_back_image'] ??
              '')
        : '';
    if (idBack.toString().isNotEmpty) {
      list.add({
        'label': 'Identification — Back',
        'type': 'identification_back',
        'idType': idType,
        'filePath': idBack.toString(),
        'fileName': _getFileName(idBack.toString()),
      });
    }

    // 3. Permit and selected firearms
    final permitImage = appState.regPermitImage.trim();
    if (appState.regHasPermit ||
        permitImage.isNotEmpty ||
        appState.regSelectedFirearmIds.isNotEmpty ||
        _firearmNames.isNotEmpty) {
      list.add({
        'label': 'Permit & Firearms',
        'type': 'permit',
        'hasPermit': appState.regHasPermit,
        'permitNumber': appState.regPermitNumber,
        'permitExpiryDate': appState.regPermitExpiryDate,
        'firearmNames': _firearmNames,
        'filePath': permitImage,
        'fileName': permitImage.isEmpty
            ? 'No permit image uploaded'
            : _getFileName(permitImage),
      });
    }

    // 4. Uploaded documents (CV, academic, trade)
    for (final doc in _documents) {
      final code = doc['document_type_code'] ?? 'document';
      final path = doc['file_path']?.toString() ?? '';
      if (path.isEmpty) continue;
      list.add({
        'label': _displayDocType(code),
        'type': code,
        'filePath': path,
        'fileName': doc['file_name'] ?? _getFileName(path),
      });
    }

    return list;
  }

  String _getFileName(String path) {
    if (path.isEmpty) return 'Unknown';
    return path.split('/').last.split('\\').last;
  }

  String _displayDocType(String code) {
    switch (code) {
      case 'cv':
        return 'Curriculum Vitae';
      case 'academic_certificate':
        return 'Academic Certificate';
      case 'trade_certificate':
        return 'Security Training Certificate';
      case 'business_license':
        return 'Agency License';
      case 'permit':
        return 'Permit & Firearms';
      default:
        return code;
    }
  }

  // ---------- Visual helpers ----------

  bool _isImagePath(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.bmp') ||
        lower.endsWith('.webp');
  }

  bool _isPdfPath(String path) => path.toLowerCase().endsWith('.pdf');

  bool _isDocPath(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.doc') || lower.endsWith('.docx');
  }

  IconData _iconForPath(String path) {
    if (_isImagePath(path)) return Icons.image_rounded;
    if (_isPdfPath(path)) return Icons.picture_as_pdf_rounded;
    if (_isDocPath(path)) return Icons.description_rounded;
    return Icons.insert_drive_file_rounded;
  }

  Color _colorForPath(String path) {
    if (_isImagePath(path)) return AppColors.teal;
    if (_isPdfPath(path)) return const Color(0xFFE05252);
    if (_isDocPath(path)) return AppColors.primary;
    return AppColors.muted;
  }

  IconData _iconForDocType(String type) {
    switch (type) {
      case 'business_license':
        return Icons.apartment_rounded;
      case 'permit':
        return Icons.shield_outlined;
      case 'profile_photo':
        return Icons.person_rounded;
      case 'identification_front':
      case 'identification_back':
      case 'nida_front':
      case 'nida_back':
        return Icons.badge_rounded;
      case 'cv':
        return Icons.article_rounded;
      case 'academic_certificate':
        return Icons.school_rounded;
      case 'trade_certificate':
        return Icons.construction_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  // ============================================================
  // Map local doc "type" → verification item "document_type"
  // ============================================================
  String? _verificationTypeFor(String localType) {
    switch (localType) {
      case 'cv':
        return 'cv';
      case 'academic_certificate':
        return 'academic_certificate';
      case 'trade_certificate':
        return 'trade_certificate';
      case 'nida_front':
        return 'nida';
      case 'nida_back':
        return 'nida';
      case 'identification_front':
      case 'identification_back':
        return 'identification';
      case 'permit':
        return 'permit';
      case 'business_license':
        return 'business_license';
      default:
        return null;
    }
  }

  Map<String, dynamic>? _verificationItemFor(String localType) {
    final items = (_verification?['documents'] as List?) ?? [];
    if (items.isEmpty) return null;

    // Prefer exact local type match, then mapped type
    for (final item in items) {
      if (item is Map && item['document_type'] == localType) {
        return Map<String, dynamic>.from(item);
      }
    }
    final mapped = _verificationTypeFor(localType);
    if (mapped == null) return null;
    for (final item in items) {
      if (item is Map && item['document_type'] == mapped) {
        return Map<String, dynamic>.from(item);
      }
    }
    if (mapped == 'identification') {
      for (final item in items) {
        if (item is Map && item['document_type'] == 'nida') {
          return Map<String, dynamic>.from(item);
        }
      }
    }
    return null;
  }

  // ============================================================
  // View document — choice of in-app or external
  // ============================================================
  void _viewDocument(String label, String filePath) {
    final fullUrl = filePath.startsWith('http')
        ? filePath
        : '${ApiService.baseUrl}/$filePath';
    final accent = _colorForPath(filePath);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_iconForPath(filePath), size: 18, color: accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'How would you like to view this document?',
              style: TextStyle(fontSize: 13, color: AppColors.muted),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  _viewInApp(label, fullUrl);
                },
                icon: const Icon(Icons.phone_android_rounded, size: 18),
                label: const Text(
                  'View In App',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final uri = Uri.parse(fullUrl);
                  try {
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                    } else {
                      _showError('Could not open externally');
                    }
                  } catch (e) {
                    _showError('Error: $e');
                  }
                },
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text(
                  'Open Externally',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _viewInApp(String label, String fullUrl) {
    final isImage = _isImagePath(fullUrl);

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        insetPadding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.pop(ctx),
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: isImage
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: InteractiveViewer(
                          child: Image.network(
                            fullUrl,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return const Padding(
                                padding: EdgeInsets.all(40),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (context, error, stack) =>
                                const Padding(
                                  padding: EdgeInsets.all(32),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.error_outline_rounded,
                                        size: 40,
                                        color: Color(0xFFE05252),
                                      ),
                                      SizedBox(height: 10),
                                      Text('Failed to load image'),
                                    ],
                                  ),
                                ),
                          ),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.insert_drive_file_rounded,
                                size: 36,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'This file type cannot be previewed in-app.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Use "Open Externally" to view it.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.faint,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // Change / re-upload
  // ============================================================
  Future<void> _changeDocument(String type, String label) async {
    try {
      final pick = await ApiService.pickAndUpload(
        allowedExtensions: type == 'permit' ||
                type == 'identification_front' ||
                type == 'identification_back'
            ? ['pdf', 'jpg', 'jpeg', 'png']
            : ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      );
      if (pick['success'] != true) {
        _showError(pick['message'] ?? 'Upload failed');
        return;
      }

      setState(() => _isUploading = true);

      final newFilePath = pick['url'] as String;
      final fileName = pick['fileName'] as String;

      // ---------- EMPLOYER: business licence ----------
      if (type == 'business_license') {
        final res = await ApiService.updateEmployerDocument(
          documentId: newFilePath,
        );
        if (res['success'] != true) {
          _showError(res['message'] ?? 'Failed to update agency license');
          return;
        }
        final appState = Provider.of<AppState>(context, listen: false);
        appState.empBusinessLicenseDocId = newFilePath;
        await _loadData();
        _showSuccess('$label updated successfully');
        return;
      }

      // ---------- EMPLOYEE: existing branches ----------
      switch (type) {
        case 'profile_photo':
          final res = await ApiService.savePersonalDetails(
            fullName: _personalInfo?['full_name'] ?? '',
            gender: _personalInfo?['gender'] ?? '',
            dateOfBirth: _personalInfo?['date_of_birth']?.toString() ?? '',
            phone: _personalInfo?['phone'] ?? '',
            email: _personalInfo?['email'] ?? '',
            countryId: _personalInfo?['country_id'] ?? '',
            regionName: _personalInfo?['region_name'] ?? '',
            physicalAddress: _personalInfo?['physical_address'] ?? '',
            yearsOfExperience:
                int.tryParse(
                  _personalInfo?['years_of_experience']?.toString() ?? '',
                ) ??
                0,
            profilePhotoDocumentId: newFilePath,
          );
          if (res['success'] != true) {
            _showError(res['message'] ?? 'Failed to update photo');
            return;
          }
          break;

        case 'identification_front':
          final res = await ApiService.saveIdentification(
            idType: (_identification?['id_type'] ?? 'NIDA').toString(),
            idNumber: (_identification?['id_number'] ??
                    _identification?['nida_number'] ??
                    '')
                .toString(),
            idFrontImage: newFilePath,
          );
          if (res['success'] != true) {
            _showError(res['message'] ?? 'Failed to update identification');
            return;
          }
          break;

        case 'identification_back':
          final res = await ApiService.saveNidaDocuments(
            nidaNumber: _identification?['nida_number'] ??
                _identification?['id_number'],
            nidaFrontImage: _identification?['nida_front_image'] ??
                _identification?['id_front_image'],
            nidaBackImage: newFilePath,
          );
          if (res['success'] != true) {
            _showError(res['message'] ?? 'Failed to update identification back');
            return;
          }
          break;

        case 'permit':
          final appState = Provider.of<AppState>(context, listen: false);
          final res = await ApiService.savePermit(
            hasPermit: appState.regHasPermit,
            permitNumber: appState.regPermitNumber,
            permitExpiryDate: appState.regPermitExpiryDate,
            permitImage: newFilePath,
            firearmIds: appState.regSelectedFirearmIds,
          );
          if (res['success'] != true) {
            _showError(res['message'] ?? 'Failed to update permit');
            return;
          }
          appState.regPermitImage = newFilePath;
          break;

        case 'cv':
        case 'academic_certificate':
        case 'trade_certificate':
          final newDocs = <Map<String, dynamic>>[];
          bool replaced = false;
          for (final d in _documents) {
            if (d['document_type_code'] == type && !replaced) {
              newDocs.add({
                'document_type_code': type,
                'file_path': newFilePath,
                'file_name': fileName,
              });
              replaced = true;
            } else {
              newDocs.add(d);
            }
          }
          if (!replaced) {
            newDocs.add({
              'document_type_code': type,
              'file_path': newFilePath,
              'file_name': fileName,
            });
          }

          String? cvPath;
          final academicPaths = <String>[];
          final tradePaths = <String>[];
          for (final d in newDocs) {
            final code = d['document_type_code'];
            final path = d['file_path'] as String?;
            if (path == null) continue;
            if (code == 'cv') cvPath = path;
            if (code == 'academic_certificate') academicPaths.add(path);
            if (code == 'trade_certificate') tradePaths.add(path);
          }

          final res = await ApiService.saveDocuments(
            cvFile: cvPath,
            academicCerts: academicPaths,
            tradeCerts: tradePaths,
          );
          if (res['success'] != true) {
            _showError(res['message'] ?? 'Failed to update document');
            return;
          }
          break;
      }

      await _loadData();
      _showSuccess('$label updated successfully');
    } catch (e) {
      _showError('Error: $e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showSuccess(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: const Color(0xFF2E9E6B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(14),
      ),
    );
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: const Color(0xFFE05252),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(14),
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
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.text),
          onPressed: () => appState.goBack(),
        ),
        title: const Text(
          'Documents',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 2.5,
                ),
              )
            : _isUploading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                          strokeWidth: 2.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Uploading document…',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'This will only take a moment',
                      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
                    ),
                  ],
                ),
              )
            : _buildBody(appState),
      ),
    );
  }

  Widget _buildBody(AppState appState) {
    final docs = _buildDocumentList();
    final isEmployer = appState.userRole == 'EMPLOYER';

    // ---------- Empty state ----------
    if (docs.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primary,
        child: ListView(
          padding: const EdgeInsets.all(32),
          children: [
            if (_verification != null) _buildVerificationBanner(),
            const SizedBox(height: 40),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.folder_open_rounded,
                      size: 40,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    isEmployer
                        ? 'No agency license on file'
                        : 'No documents yet',
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isEmployer
                        ? 'Upload your agency license so employers\ncan verify your agency.'
                        : 'Documents you upload will show up here.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (isEmployer) ...[
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () =>
                          _changeDocument('business_license', 'Agency License'),
                      icon: const Icon(Icons.upload_rounded, size: 18),
                      label: const Text(
                        'Upload Agency License',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 13,
                          horizontal: 22,
                        ),
                        elevation: 0,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    // ---------- Non-empty list ----------
    return RefreshIndicator(
      onRefresh: _loadData,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        children: [
          // Verification banner (both roles)
          if (_verification != null) _buildVerificationBanner(),

          Padding(
            padding: const EdgeInsets.only(bottom: 14, left: 2, top: 2),
            child: Text(
              '${docs.length} document${docs.length == 1 ? '' : 's'} on file',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          ),

          ...docs.map(_buildDocTile),
        ],
      ),
    );
  }

  // ============================================================
  // Verification banner
  // ============================================================
  Widget _buildVerificationBanner() {
    final status = _verification?['overall_status'] as String?;
    if (status == null) return const SizedBox.shrink();

    final statusColor = status == 'fully_verified'
        ? AppColors.success
        : status == 'action_required'
        ? AppColors.danger
        : AppColors.orange;

    final statusLabel = status == 'fully_verified'
        ? 'Fully Verified'
        : status == 'action_required'
        ? 'Action Required'
        : 'Verification Pending';

    final icon = status == 'fully_verified'
        ? Icons.verified_rounded
        : status == 'action_required'
        ? Icons.error_rounded
        : Icons.schedule_rounded;

    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(icon, color: statusColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusLabel,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // Per-document tile with verification status
  // ============================================================
  Widget _buildDocTile(Map<String, dynamic> doc) {
    final path = (doc['filePath'] ?? '').toString();
    final type = doc['type'] as String;
    final fileName = (doc['fileName'] ?? '').toString();
    final accent = _colorForPath(path);
    final firearmNames = (doc['firearmNames'] as List? ?? [])
        .map((name) => name.toString())
        .where((name) => name.isNotEmpty)
        .toList();

    // Match against the verification summary (if any)
    final verifItem = _verificationItemFor(type);
    final vStatus = verifItem?['status'] as String?;
    final reason = verifItem?['rejection_reason'] as String?;

    final isApproved = vStatus == 'approved';
    final isRejected = vStatus == 'rejected';

    final statusColor = isApproved
        ? AppColors.success
        : isRejected
        ? AppColors.danger
        : AppColors.orange;

    final statusText = isApproved
        ? 'Approved'
        : isRejected
        ? 'Rejected'
        : 'Pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_iconForDocType(type), color: accent, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc['label'] as String,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            _iconForPath(path),
                            size: 12,
                            color: AppColors.faint,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.faint,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Status badge (only when verification item exists)
                if (vStatus != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: statusColor,
                      ),
                    ),
                  ),
              ],
            ),

            if (type == 'identification_front' ||
                type == 'identification_back') ...[
              const SizedBox(height: 8),
              Text(
                'ID type: ${doc['idType'] ?? 'Identification'}',
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              if (doc['idNumber']?.toString().isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    'ID number: ${doc['idNumber']}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ),
            ],
            if (type == 'permit') ...[
              const SizedBox(height: 10),
              Text(
                'Permit: ${doc['hasPermit'] == true ? 'Yes' : 'No'}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              if (doc['hasPermit'] == true &&
                  doc['permitNumber']?.toString().isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    'Certificate number: ${doc['permitNumber']}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ),
              if (doc['hasPermit'] == true &&
                  doc['permitExpiryDate']?.toString().isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    'Expiry date: ${doc['permitExpiryDate']}',
                    style: const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ),
              if (firearmNames.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Firearms',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: firearmNames
                      .map(
                        (name) => Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(name),
                          backgroundColor: AppColors.successBg,
                          labelStyle: const TextStyle(
                            color: AppColors.success,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],

            // Rejection reason (only when rejected)
            if (isRejected && reason != null && reason.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: AppColors.danger,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Reason: $reason',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: path.isEmpty
                        ? null
                        : () => _viewDocument(
                            doc['label'] as String,
                            path,
                          ),
                    icon: const Icon(Icons.visibility_outlined, size: 16),
                    label: const Text(
                      'View',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _changeDocument(
                      doc['type'] as String,
                      doc['label'] as String,
                    ),
                    icon: const Icon(Icons.upload_rounded, size: 16),
                    label: Text(
                      isRejected
                      ? 'Re-upload'
                      : (path.isEmpty ? 'Upload' : 'Change'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.text,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
