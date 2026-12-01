import 'package:flutter/material.dart';
import '../core/colors.dart';

class VerificationBanner extends StatelessWidget {
  final String status; // 'pending', 'verified', 'action_required'

  const VerificationBanner({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color iconColor;
    IconData iconData;
    String title;
    String description;

    if (status == 'verified') {
      bg = AppColors.successBg;
      iconColor = AppColors.success;
      iconData = Icons.verified_user;
      title = 'Profile Verified';
      description =
          'Your documents have been verified by our recruitment team.';
    } else if (status == 'action_required') {
      bg = AppColors.dangerBg;
      iconColor = AppColors.danger;
      iconData = Icons.warning_amber_rounded;
      title = 'Action Required';
      description = 'Please re-upload your permit or passport document.';
    } else {
      bg = AppColors.orangeBg;
      iconColor = const Color(0xFFB15C0C);
      iconData = Icons.access_time_rounded;
      title = 'Verification Pending';
      description =
          'Your profile is active and you can view jobs. Our team is reviewing your documents.';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(iconData, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: iconColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: const TextStyle(
                    fontSize: 11,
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
}
