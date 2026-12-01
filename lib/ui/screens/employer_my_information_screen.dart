import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';

class EmployerMyInformationScreen extends StatefulWidget {
  const EmployerMyInformationScreen({super.key});

  @override
  State<EmployerMyInformationScreen> createState() =>
      _EmployerMyInformationScreenState();
}

class _EmployerMyInformationScreenState
    extends State<EmployerMyInformationScreen> {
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
      // Fetch fresh employer profile from backend
      await appState.loadEmployerProfile();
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

  Widget _buildRow(String label, String value,
      {Widget? extra, bool isLast = false}) {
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
            child: extra ??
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

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final isCompany = appState.empRegistrationType == 'COMPANY';

    final displayName = isCompany
        ? (appState.empCompanyName.isNotEmpty
            ? appState.empCompanyName
            : 'Company')
        : (appState.empFullName.isNotEmpty ? appState.empFullName : 'You');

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
                            child: const Icon(Icons.error_outline_rounded,
                                color: AppColors.muted, size: 32),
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
                            icon: const Icon(Icons.refresh_rounded,
                                size: 16, color: AppColors.primary),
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
                        // HEADER: avatar + name + type badge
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
                                    (isCompany
                                            ? AppColors.primary
                                            : AppColors.orange)
                                        .withValues(alpha: 0.85),
                                    (isCompany
                                            ? AppColors.primary
                                            : AppColors.orange)
                                        .withValues(alpha: 0.55),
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
                                        isCompany ? 'Company' : 'Individual',
                                        isCompany
                                            ? AppColors.primary
                                            : AppColors.orange,
                                        icon: isCompany
                                            ? Icons.business_rounded
                                            : Icons.person_rounded,
                                      ),
                                      if (appState
                                          .empBusinessLicenseDocId
                                          .isNotEmpty) ...[
                                        const SizedBox(width: 6),
                                        _buildStatusBadge(
                                          'Agency Verified',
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
                        // IDENTITY (Company OR Individual)
                        // ============================================
                        _buildCard(
                          title:
                              isCompany ? 'Company Details' : 'Personal Details',
                          icon: isCompany
                              ? Icons.apartment_rounded
                              : Icons.badge_outlined,
                          children: isCompany
                              ? [
                                  _buildRow(
                                    'Company name',
                                    appState.empCompanyName.isNotEmpty
                                        ? appState.empCompanyName
                                        : 'Not set',
                                  ),
                                  _buildRow(
                                    'Contact person',
                                    appState.empContactPersonName.isNotEmpty
                                        ? appState.empContactPersonName
                                        : 'Not set',
                                  ),
                                  _buildRow(
                                    'Position',
                                    appState.empContactPersonPosition
                                            .isNotEmpty
                                        ? appState.empContactPersonPosition
                                        : 'Not set',
                                    isLast: true,
                                  ),
                                ]
                              : [
                                  _buildRow(
                                    'Full name',
                                    appState.empFullName.isNotEmpty
                                        ? appState.empFullName
                                        : 'Not set',
                                  ),
                                  _buildRow(
                                    'NIDA number',
                                    appState.empNidaNumber.isNotEmpty
                                        ? appState.empNidaNumber
                                        : 'Not set',
                                    isLast: true,
                                  ),
                                ],
                        ),
                        const SizedBox(height: 14),

                        // ============================================
                        // CONTACT INFORMATION
                        // ============================================
                        _buildCard(
                          title: 'Contact Information',
                          icon: Icons.alternate_email_rounded,
                          children: [
                            _buildRow(
                              'Email address',
                              appState.empEmail.isNotEmpty
                                  ? appState.empEmail
                                  : 'Not set',
                            ),
                            _buildRow(
                              'Phone number',
                              appState.empPhone.isNotEmpty
                                  ? appState.empPhone
                                  : 'Not set',
                            ),
                            _buildRow(
                              'Physical address',
                              appState.empAddress.isNotEmpty
                                  ? appState.empAddress
                                  : 'Not set',
                            ),
                            _buildRow(
                              'Website',
                              appState.empWebsite.isNotEmpty
                                  ? appState.empWebsite
                                  : 'Not set',
                              isLast: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // ============================================
                        // LOCATION
                        // ============================================
                        _buildCard(
                          title: 'Location',
                          icon: Icons.location_on_outlined,
                          children: [
                            _buildRow(
                              'Country',
                              appState.empCountryName.isNotEmpty
                                  ? appState.empCountryName
                                  : 'Not set',
                            ),
                            _buildRow(
                              'Region',
                              appState.empRegionName.isNotEmpty
                                  ? appState.empRegionName
                                  : 'Not set',
                              isLast: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // ============================================
                        // BUSINESS LICENSE (Company only)
                        // ============================================
                        if (isCompany)
                          _buildCard(
                            title: 'Agency License',
                            icon: Icons.description_outlined,
                            trailing: appState
                                    .empBusinessLicenseDocId.isNotEmpty
                                ? _buildStatusBadge(
                                    'Uploaded',
                                    AppColors.teal,
                                    icon: Icons.check_circle_rounded,
                                  )
                                : _buildStatusBadge(
                                    'Not uploaded',
                                    AppColors.muted,
                                    icon: Icons.upload_file_rounded,
                                  ),
                            children: [
                              _buildRow(
                                'Status',
                                appState.empBusinessLicenseDocId.isNotEmpty
                                    ? 'Document on file'
                                    : 'No document uploaded',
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
