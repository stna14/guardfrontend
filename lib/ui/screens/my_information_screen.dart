import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../../services/api_service.dart';

class MyInformationScreen extends StatefulWidget {
  const MyInformationScreen({super.key});

  @override
  State<MyInformationScreen> createState() => _MyInformationScreenState();
}

class _MyInformationScreenState extends State<MyInformationScreen> {
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final appState = Provider.of<AppState>(context, listen: false);

    try {
      // Fetch full employee profile and populate AppState
      final result = await ApiService.getEmployeeProfile();
      if (result['success']) {
        final data = result['data'];

        // Personal
        appState.regFullName = data['personal_info']?['full_name'] ?? '';
        appState.regGender = data['personal_info']?['gender'] ?? '';
        appState.regDob =
            data['personal_info']?['date_of_birth']?.toString() ?? '';
        appState.regPhone =
            data['personal_info']?['phone'] ?? appState.regPhone;
        appState.regEmail =
            data['personal_info']?['email'] ?? appState.regEmail;
        appState.regCountryName = data['personal_info']?['country_name'] ?? '';
        appState.regRegion = data['personal_info']?['region_name'] ?? '';

        // NIDA (optional)
        appState.regNidaNumber = data['identification']?['nida_number'] ?? '';
        appState.regNidaFront =
            data['identification']?['nida_front_image'] ?? '';
        appState.regNidaBack = data['identification']?['nida_back_image'] ?? '';

        // Permit
        appState.regHasPermit = data['permit_info']?['has_permit'] ?? false;
        appState.regPermitNumber = data['permit_info']?['permit_number'] ?? '';
      }

      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  // ---------- Helpers ----------

  String _formatDate(String dateStr) {
    if (dateStr.isEmpty) return 'Not set';
    // Handle ISO format with time (e.g., "1995-01-01T00:00:00")
    if (dateStr.contains('T')) return dateStr.split('T').first;
    return dateStr;
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  Widget _buildRow(
    String label,
    String value, {
    Widget? extra,
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: AppColors.muted.withValues(alpha: 0.12),
                  width: 1,
                ),
              ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.muted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child:
                extra ??
                Text(
                  value,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                    height: 1.3,
                  ),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String label, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    Widget? trailing,
    required List<Widget> children,
  }) {
    return Container(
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
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, size: 15, color: AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.text,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ],
                ),
                if (trailing != null) trailing,
              ],
            ),
            const SizedBox(height: 10),
            ...children,
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);

    final displayName = appState.regFullName.isNotEmpty
        ? appState.regFullName
        : 'You';
    final hasNida =
        appState.regNidaNumber.isNotEmpty ||
        appState.regNidaFront.isNotEmpty ||
        appState.regNidaBack.isNotEmpty;
    final hasPermit = appState.regHasPermit;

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
          'My Information',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        centerTitle: true,
        // ✅ Edit button removed
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 2.5,
                ),
              )
            : _error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.muted.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.muted,
                          size: 32,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                      TextButton.icon(
                        onPressed: () {
                          setState(() => _isLoading = true);
                          _loadData();
                        },
                        icon: const Icon(
                          Icons.refresh_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        label: const Text(
                          'Retry',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ============================================
                    // HEADER: avatar + name + status badges
                    // ============================================
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.orange.withValues(alpha: 0.85),
                                AppColors.orange.withValues(alpha: 0.55),
                              ],
                            ),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _initials(displayName),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.text,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  _buildStatusBadge(
                                    'Individual',
                                    AppColors.orange,
                                    icon: Icons.person_rounded,
                                  ),
                                  if (hasPermit) ...[
                                    const SizedBox(width: 6),
                                    _buildStatusBadge(
                                      'Permit Verified',
                                      AppColors.teal,
                                      icon: Icons.verified_rounded,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    // ============================================
                    // PERSONAL DETAILS
                    // ============================================
                    _buildCard(
                      title: 'Personal Details',
                      icon: Icons.badge_outlined,
                      children: [
                        _buildRow(
                          'Full name',
                          appState.regFullName.isNotEmpty
                              ? appState.regFullName
                              : 'Not set',
                        ),
                        _buildRow(
                          'Gender',
                          appState.regGender.isNotEmpty
                              ? appState.regGender
                              : 'Not set',
                        ),
                        _buildRow(
                          'Date of birth',
                          _formatDate(appState.regDob),
                        ),
                        _buildRow(
                          'Phone number',
                          appState.regPhone.isNotEmpty
                              ? appState.regPhone
                              : 'Not set',
                        ),
                        _buildRow(
                          'Email address',
                          appState.regEmail.isNotEmpty
                              ? appState.regEmail
                              : 'Not set',
                        ),
                        _buildRow(
                          'Country',
                          appState.regCountryName.isNotEmpty
                              ? appState.regCountryName
                              : 'Not set',
                        ),
                        _buildRow(
                          'Region',
                          appState.regRegion.isNotEmpty
                              ? appState.regRegion
                              : 'Not set',
                          isLast: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // ============================================
                    // NIDA — only shown if user provided it
                    // ============================================
                    if (hasNida) ...[
                      _buildCard(
                        title: 'National ID (NIDA)',
                        icon: Icons.credit_card_outlined,
                        trailing: _buildStatusBadge(
                          'Provided',
                          AppColors.teal,
                          icon: Icons.check_circle_rounded,
                        ),
                        children: [
                          if (appState.regNidaNumber.isNotEmpty)
                            _buildRow('NIDA number', appState.regNidaNumber),
                          if (appState.regNidaFront.isNotEmpty)
                            _buildRow(
                              'Front image',
                              '',
                              extra: _buildStatusBadge(
                                'Uploaded',
                                AppColors.teal,
                              ),
                            ),
                          if (appState.regNidaBack.isNotEmpty)
                            _buildRow(
                              'Back image',
                              '',
                              extra: _buildStatusBadge(
                                'Uploaded',
                                AppColors.teal,
                              ),
                              isLast: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],

                    // ============================================
                    // PERMIT INFORMATION — only permit number + guard role
                    // ============================================
                    _buildCard(
                      title: 'Permit Information',
                      icon: Icons.security_outlined,
                      trailing: _buildStatusBadge(
                        hasPermit ? 'Provided' : 'No Permit',
                        hasPermit ? AppColors.teal : AppColors.muted,
                        icon: hasPermit
                            ? Icons.check_circle_rounded
                            : Icons.upload_file_rounded,
                      ),
                      children: [
                        _buildRow(
                          'Permit',
                          hasPermit
                              ? 'Permit Number: ${appState.regPermitNumber}'
                              : 'No Permit',
                          isLast: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
