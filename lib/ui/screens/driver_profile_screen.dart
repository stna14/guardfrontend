import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class DriverProfileScreen extends StatefulWidget {
  const DriverProfileScreen({super.key});

  @override
  State<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends State<DriverProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _employeeData;
  String? _applicationId;
  bool _isAccepted = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadEmployeeData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadEmployeeData() async {
    final appState = Provider.of<AppState>(context, listen: false);
    final driver = appState.selectedDriver;
    final employeeId = driver?['employee_id'];

    if (employeeId == null) {
      setState(() {
        _isLoading = false;
        _error = 'No employee ID found';
      });
      return;
    }

    _applicationId = driver?['application_id'];
    _isAccepted = driver?['status']?.toString().toLowerCase() == 'accepted';

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final result = await ApiService.getEmployeeProfileById(employeeId);
    if (mounted) {
      if (result['success']) {
        setState(() {
          _employeeData = result['data'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = result['message'] ?? 'Failed to load profile';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _updateApplicationStatus(String status) async {
    if (_applicationId == null) return;

    final wasAccepted = _isAccepted;
    if (status == 'accepted') {
      setState(() => _isAccepted = true);
    }

    final result = await ApiService.updateApplicationStatus(
      applicationId: _applicationId!,
      status: status,
    );

    if (!mounted) return;

    if (result['success']) {
      if (status != 'accepted') {
        Provider.of<AppState>(context, listen: false).goBack();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Application ${status.toLowerCase()}ed')),
      );
    } else {
      if (status == 'accepted') {
        setState(() => _isAccepted = wasAccepted);
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Failed to update status')),
      );
    }
  }

  void _openContactSheet({
    required String name,
    required String phone,
    required String email,
  }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) =>
          _ContactDriverSheet(name: name, phone: phone, email: email),
    );
  }

  void _rejectApplication() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reject application?'),
        content: const Text('This application will be marked as rejected.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _updateApplicationStatus('rejected');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  void _acceptApplication() {
    _updateApplicationStatus('accepted');
  }

  Color _avatarColor(String? name) {
    if (name == null || name.isEmpty) return AppColors.primary;
    final colors = [
      AppColors.primary,
      AppColors.teal,
      AppColors.orange,
      AppColors.success,
      AppColors.primaryLight,
    ];
    return colors[name.codeUnitAt(0) % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final driver = appState.selectedDriver ?? {};

    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: AppColors.bg,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadEmployeeData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final data = _employeeData ?? {};
    final personal = data['personal_info'] ?? {};
    final permitInfo = data['permit_info'] ?? {};
    final hasPermit = permitInfo['has_permit'] == true;
    final documents = (data['documents'] as List?) ?? [];
    final identification = data['identification'] ?? {};

    final name = personal['full_name'] ?? driver['name'] ?? 'Unknown';
    final role = driver['role'] ?? 'Guard';
    final location = personal['region_name'] ?? driver['location'] ?? '—';
    final email = personal['email'] ?? driver['email'] ?? '—';
    final phone = personal['phone'] ?? driver['phone'] ?? '—';
    final initials = _getInitials(name);
    final avatarColor = _avatarColor(name);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: 240,
              pinned: true,
              backgroundColor: AppColors.primaryDeep,
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () {
                  appState.screenStack.isNotEmpty
                      ? appState.goBack()
                      : appState.navigateTo('employerDashboard');
                },
              ),
              actions: [
                IconButton(
                  icon: const Icon(
                    Icons.favorite_border_rounded,
                    color: Colors.white,
                  ),
                  onPressed: () {},
                ),
                const SizedBox(width: 4),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.primaryDeep, AppColors.primary],
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 12),
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: avatarColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.success,
                              width: 3,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initials,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          role,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Verified Guard',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: Colors.white70,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              location,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: Colors.white70,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        icon: Icons.badge_rounded,
                        color: AppColors.orange,
                        label: 'Permit',
                        value: hasPermit ? 'Yes' : 'No',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.folder_rounded,
                        color: AppColors.primary,
                        label: 'Documents',
                        value:
                            '${_countDocuments(personal, identification, permitInfo, documents)}',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarDelegate(
                TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.muted,
                  indicatorColor: AppColors.primary,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  tabs: const [
                    Tab(text: 'Profile'),
                    Tab(text: 'Documents'),
                  ],
                ),
                Colors.white,
              ),
            ),
          ];
        },
        body: TabBarView(
          controller: _tabController,
          children: [
            _ProfileTabContent(
              name: name,
              location: location,
              email: email,
              phone: phone,
              hasPermit: hasPermit,
            ),
            _DocumentsTabContent(
              personalInfo: personal,
              documents: documents,
              identification: identification,
              permitInfo: permitInfo,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
          child: appState.selectedDriverFromApplication && !_isAccepted
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _rejectApplication,
                        icon: const Icon(Icons.close_rounded, size: 18),
                        label: const Text('Reject'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                          side: const BorderSide(color: AppColors.danger),
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _acceptApplication,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text('Accept'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _openContactSheet(
                      name: name,
                      phone: phone,
                      email: email,
                    ),
                    icon: const Icon(Icons.phone_rounded, size: 18),
                    label: const Text(
                      'Contact Guard',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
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

  int _countDocuments(
    Map<String, dynamic> personal,
    Map<String, dynamic> identification,
    Map<String, dynamic> permitInfo,
    List<dynamic> documents,
  ) {
    int count = 0;
    if (personal['profile_photo_document_id'] != null &&
        personal['profile_photo_document_id'].isNotEmpty)
      count++;
    if (identification['nida_front_image'] != null &&
        identification['nida_front_image'].isNotEmpty)
      count++;
    if (identification['nida_back_image'] != null &&
        identification['nida_back_image'].isNotEmpty)
      count++;
    if (permitInfo['permit_image'] != null &&
        permitInfo['permit_image'].isNotEmpty) {
      count++;
    }
    count += documents.length;
    return count;
  }
}

// ---------------------------------------------------------------------------
// Helpers (unchanged)
// ---------------------------------------------------------------------------
class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _StatTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  final Color background;
  const _TabBarDelegate(this.tabBar, this.background);

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(color: background, child: tabBar);
  }

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  bool shouldRebuild(_TabBarDelegate oldDelegate) => false;
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Widget? trailing;
  const _InfoRow({required this.label, required this.value, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}

// ============================================================
// PROFILE TAB
// ============================================================
class _ProfileTabContent extends StatelessWidget {
  final String name;
  final String location;
  final String email;
  final String phone;
  final bool hasPermit;

  const _ProfileTabContent({
    required this.name,
    required this.location,
    required this.email,
    required this.phone,
    required this.hasPermit,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        const _SectionTitle('Personal Information'),
        _Card(
          child: Column(
            children: [
              _InfoRow(label: 'Full Name', value: name),
              _InfoRow(label: 'Location', value: location),
              _InfoRow(label: 'Email', value: email),
              _InfoRow(label: 'Phone', value: phone),
            ],
          ),
        ),
        const _SectionTitle('Permit Information'),
        _Card(
          child: Column(
            children: [
              _InfoRow(label: 'Permit', value: hasPermit ? 'Yes' : 'No'),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DOCUMENTS TAB – In‑app preview with Image.network for images
// ============================================================
class _DocumentsTabContent extends StatelessWidget {
  final Map<String, dynamic> personalInfo;
  final List<dynamic> documents;
  final Map<String, dynamic> identification;
  final Map<String, dynamic> permitInfo;

  const _DocumentsTabContent({
    required this.personalInfo,
    required this.documents,
    required this.identification,
    required this.permitInfo,
  });

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> allDocs = [];

    // Helper to build full URL
    String _getFileUrl(String filePath) {
      if (filePath.startsWith('http')) return filePath;
      return '${ApiService.baseUrl}/$filePath';
    }

    // 1. Profile photo
    final profilePhoto = personalInfo['profile_photo_document_id'];
    if (profilePhoto != null && profilePhoto.isNotEmpty) {
      allDocs.add({
        'label': 'Profile Photo',
        'fileName': 'profile_photo.jpg',
        'status': 'verified',
        'type': 'profile',
        'filePath': profilePhoto,
        'fullUrl': _getFileUrl(profilePhoto),
      });
    }

    // 2. Documents from EmployeeDocument table (CV, academic, trade)
    for (var doc in documents) {
      final docType = doc['document_type_code'] ?? 'document';
      final fileName = doc['file_name'] ?? 'File';
      final filePath = doc['file_path'] ?? '';
      final status = doc['verified_status'] ?? 'pending';
      allDocs.add({
        'label': _displayDocType(docType),
        'fileName': fileName,
        'status': status,
        'type': 'uploaded',
        'filePath': filePath,
        'fullUrl': filePath.isNotEmpty ? _getFileUrl(filePath) : null,
      });
    }

    // 3. NIDA images
    if (identification['nida_front_image'] != null &&
        identification['nida_front_image'].isNotEmpty) {
      final path = identification['nida_front_image'];
      allDocs.add({
        'label': 'NIDA Front',
        'fileName': 'nida_front.jpg',
        'status': 'verified',
        'type': 'nida',
        'filePath': path,
        'fullUrl': _getFileUrl(path),
      });
    }
    if (identification['nida_back_image'] != null &&
        identification['nida_back_image'].isNotEmpty) {
      final path = identification['nida_back_image'];
      allDocs.add({
        'label': 'NIDA Back',
        'fileName': 'nida_back.jpg',
        'status': 'verified',
        'type': 'nida',
        'filePath': path,
        'fullUrl': _getFileUrl(path),
      });
    }

    // 4. Permit image
    if (permitInfo['permit_image'] != null &&
        permitInfo['permit_image'].isNotEmpty) {
      final path = permitInfo['permit_image'];
      allDocs.add({
        'label': 'Permit',
        'fileName': 'permit.jpg',
        'status': 'verified',
        'type': 'permit',
        'filePath': path,
        'fullUrl': _getFileUrl(path),
      });
    }

    if (allDocs.isEmpty) {
      return const Center(
        child: Text(
          'No documents uploaded',
          style: TextStyle(color: AppColors.muted),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(18),
      itemCount: allDocs.length,
      itemBuilder: (context, i) {
        final doc = allDocs[i];
        final status = doc['status'] ?? 'pending';
        final isVerified = status == 'verified' || status == 'approved';
        final statusDisplay = isVerified ? 'Verified' : 'Pending';
        final statusColor = isVerified ? AppColors.success : AppColors.orange;
        final fullUrl = doc['fullUrl'] as String?;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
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
                  color: AppColors.recruitBlue,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.description_rounded,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc['label'] as String,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    Text(
                      doc['fileName'] as String,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.faint,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusDisplay,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  if (fullUrl == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('File not available')),
                    );
                    return;
                  }
                  _showDocumentPreview(
                    context,
                    doc['label'] as String,
                    fullUrl,
                  );
                },
                child: const Text(
                  'View',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDocumentPreview(
    BuildContext context,
    String label,
    String fullUrl,
  ) {
    // Check if it's an image
    final isImage = [
      '.jpg',
      '.jpeg',
      '.png',
      '.gif',
      '.bmp',
    ].any((ext) => fullUrl.toLowerCase().endsWith(ext));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: isImage
            ? InteractiveViewer(
                child: Image.network(
                  fullUrl,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Center(
                      child: CircularProgressIndicator(
                        value: loadingProgress.expectedTotalBytes != null
                            ? loadingProgress.cumulativeBytesLoaded /
                                  loadingProgress.expectedTotalBytes!
                            : null,
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline, size: 48, color: Colors.red),
                        SizedBox(height: 8),
                        Text('Failed to load image'),
                      ],
                    );
                  },
                ),
              )
            : Container(
                padding: const EdgeInsets.all(24),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.insert_drive_file,
                      size: 64,
                      color: AppColors.primary,
                    ),
                    SizedBox(height: 8),
                    Text('Preview not available for this file type.'),
                  ],
                ),
              ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _displayDocType(String code) {
    switch (code) {
      case 'cv':
        return 'Curriculum Vitae';
      case 'academic_certificate':
        return 'Academic Certificate';
      case 'trade_certificate':
        return 'Security Training Certificate';
      default:
        return code;
    }
  }
}

// ============================================================
// CONTACT DRIVER SHEET
// ============================================================
class _ContactDriverSheet extends StatelessWidget {
  final String name;
  final String phone;
  final String email;
  const _ContactDriverSheet({
    required this.name,
    required this.phone,
    required this.email,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          Stack(
            children: [
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primaryLight, AppColors.primary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.phone_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Contact Guard',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Get in touch with $name',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _ContactCard(
            icon: Icons.phone_rounded,
            label: 'Phone Number',
            value: phone,
            subtitle: 'Tap to call directly',
            onAction: () {
              Navigator.of(context).pop();
              _showSnack(context, 'Calling $phone…');
            },
          ),
          const SizedBox(height: 10),
          _ContactCard(
            icon: Icons.email_rounded,
            label: 'Email Address',
            value: email,
            subtitle: 'Tap to send an email',
            onAction: () {
              Navigator.of(context).pop();
              _showSnack(context, 'Opening email to $email…');
            },
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.recruitBlue,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primary,
                  size: 16,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'You can contact the guard directly to discuss job details and next steps.',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.text,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: AppColors.primary),
    );
  }
}

class _ContactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onAction;

  const _ContactCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.recruitBlue,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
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
          IconButton(
            onPressed: onAction,
            icon: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}
