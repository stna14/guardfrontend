import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../widgets/verification_banner.dart';
import '../widgets/app_card.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppColors.faint),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final completionPct = appState.profileCompletionPercentage;

    return SingleChildScrollView(
      child: Column(
        children: [
          // Hero Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 18),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryDeep, AppColors.primary],
              ),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(26),
                bottomRight: Radius.circular(26),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.orange,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 3),
                  ),
                  child: const Center(
                    child: Text(
                      'AH',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  appState.regFullName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Employee ID: EMP-000482',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFFC6CEEE),
                    fontFamily: 'monospace',
                  ),
                ),
                const SizedBox(height: 16),
                // Profile Completion Ring Card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                  ),
                  child: Row(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 48,
                            height: 48,
                            child: CircularProgressIndicator(
                              value: completionPct / 100.0,
                              strokeWidth: 5,
                              backgroundColor: Colors.white.withValues(alpha: 0.25),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.orange,
                              ),
                            ),
                          ),
                          Text(
                            '$completionPct%',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Profile Completion',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              completionPct < 100
                                  ? 'Upload documents to reach 100%'
                                  : 'Profile fully completed!',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: Color(0xFFC6CEEE),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Verification Banner
          VerificationBanner(status: appState.verificationStatus),

          const SizedBox(height: 16),

          // Menu Panel 1
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: AppCard(
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.badge_outlined,
                    title: 'My Information',
                    subtitle: 'Personal, ID, professional & security details',
                    onTap: () => appState.navigateTo('myInformation'),
                  ),
                  const Divider(height: 1, thickness: 1, color: AppColors.border),
                  _buildMenuItem(
                    icon: Icons.description_outlined,
                    title: 'Documents',
                    subtitle: 'Manage uploads and verification status',
                    onTap: () => appState.navigateTo('documents'),
                  ),
                  const Divider(height: 1, thickness: 1, color: AppColors.border),
                  _buildMenuItem(
                    icon: Icons.bookmark_border_rounded,
                    title: 'Saved Jobs',
                    subtitle: 'Bookmarked security roles',
                    onTap: () => appState.setBottomTab(3),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Menu Panel 2
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: AppCard(
              child: _buildMenuItem(
                icon: Icons.settings_outlined,
                title: 'Account Settings',
                subtitle: 'Password, notifications & legal',
                onTap: () => appState.setBottomTab(4),
              ),
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}
