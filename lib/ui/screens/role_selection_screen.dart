// =============================================================================
// RoleSelectionScreen
// -----------------------------------------------------------------------------
// Purpose:
//   Lets a brand-new user pick between two roles: Guard (employee) or
//   Employer. The selection is stored in AppState.userRole and dispatches
//   the user to the appropriate signup flow.
//
// Navigation:
//   In:  from WelcomeScreen via AppState.navigateTo('roleSelection').
//   Out: -> SignupScreen                (setUserRole('employee'))
//        -> SignupScreen                (setUserRole('employer'))
//   Back: -> WelcomeScreen
//
// Key state:
//   AppState.userRole  (String?)  set via AppState.setUserRole(role).
//
// Editing tips:
//   - The horizontal PageView uses viewportFraction 0.85 so neighbouring
//     cards peek on the sides. Adjust to taste.
//   - Each role card is built by _buildRoleCard(); tweak its visuals there.
//   - Icons/guard vs business are mapped to AppColors.primary vs orange to
//     match brand palette.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/colors.dart';
import '../state/app_state.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context, listen: false);
    final pageController = PageController(viewportFraction: 0.85);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(250),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryDeep, AppColors.primary],
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(32),
              bottomRight: Radius.circular(32),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                        onPressed: () => appState.navigateTo('welcome'),
                      ),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Choose Your Role',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    height: 110,
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    child: const Icon(
                      Icons.person_outline,
                      size: 56,
                      color: AppColors.orange,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: pageController,
                scrollDirection: Axis.horizontal,
                children: [
                  _buildRoleCard(
                    context,
                    title: 'I am a Guard',
                    subtitle:
                        'Find security jobs, manage applications, and grow your career',
                    icon: Icons.security_rounded,
                    color: AppColors.primary,
                    onTap: () {
                      appState.setUserRole('employee');
                      appState.navigateTo('signup');
                    },
                  ),
                  _buildRoleCard(
                    context,
                    title: 'I am an Employer',
                    subtitle:
                        'Post jobs, hire professional guards, and manage applicants',
                    icon: Icons.business_rounded,
                    color: AppColors.orange,
                    onTap: () {
                      appState.setUserRole('employer');
                      appState.navigateTo('signup');
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Text(
                    'Swipe to choose your role',
                    style: TextStyle(fontSize: 12, color: AppColors.faint),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.swipe_left_rounded, color: AppColors.faint),
                      const SizedBox(width: 8),
                      Icon(Icons.swipe_right_rounded, color: AppColors.faint),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoleCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    final size = MediaQuery.of(context).size;
    final isSmallScreen = size.width < 360;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: MediaQuery.of(context).size.width * 0.75,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color, color.withValues(alpha: 0.85)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.2),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: isSmallScreen ? 48 : 60,
                height: isSmallScreen ? 48 : 60,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  icon,
                  size: isSmallScreen ? 26 : 32,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: isSmallScreen ? 12 : 16),
              Text(
                title,
                style: TextStyle(
                  fontSize: isSmallScreen ? 16 : 18,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: isSmallScreen ? 4 : 6),
              Flexible(
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 16 : 20,
                  ),
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: isSmallScreen ? 11 : 12,
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1.3,
                    ),
                  ),
                ),
              ),
              SizedBox(height: isSmallScreen ? 12 : 16),
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isSmallScreen ? 18 : 22,
                  vertical: isSmallScreen ? 8 : 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Continue',
                  style: TextStyle(
                    fontSize: isSmallScreen ? 12 : 13,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
