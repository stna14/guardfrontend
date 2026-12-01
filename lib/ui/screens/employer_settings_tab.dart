import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';
import '../widgets/app_card.dart';
import '../../services/api_service.dart';

class EmployerSettingsTab extends StatelessWidget {
  const EmployerSettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Manage your account and preferences',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.muted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          _buildSection(
            title: 'ACCOUNT',
            rows: [
              _buildRow(
                Icons.business_outlined,
                'Company Information',
                onTap: () => appState.navigateTo('employerMyInformation'),
              ),
              _buildDivider(),
              _buildRow(
                Icons.description_outlined,
                'Documents',
                onTap: () => appState.navigateTo('documents'),
              ),
              _buildDivider(),
              _buildRow(
                Icons.settings_rounded,
                'Account Settings',
                onTap: () => appState.navigateTo('accountSettings'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSection(
            title: 'SUBSCRIPTION',
            rows: [
              _buildRow(
                Icons.card_membership_rounded,
                'Subscription',
                onTap: () => appState.navigateTo('subscription'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSection(
            title: 'NOTIFICATIONS',
            rows: [
              _buildRow(
                Icons.notifications_none_rounded,
                'Notifications',
                onTap: () => appState.navigateTo('notificationSettings'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildSection(
            title: 'SUPPORT',
            rows: [_buildRow(Icons.headset_mic_outlined, 'Contact Support')],
          ),
          const SizedBox(height: 24),
          AppCard(
            onTap: () async {
              appState.stopUnreadPolling();
              await ApiService.logout();
              appState.resetRegistration();
              appState.navigateTo('login');
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.logout_rounded, size: 18, color: AppColors.danger),
                  SizedBox(width: 10),
                  Text(
                    'Log Out',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.danger,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required List<Widget> rows}) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: AppColors.primary,
              ),
            ),
          ),
          ...rows,
        ],
      ),
    );
  }

  Widget _buildRow(
    IconData icon,
    String title, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 13,
              color: AppColors.faint,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() =>
      const Divider(height: 1, thickness: 1, color: AppColors.border);
}
