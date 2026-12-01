import 'package:flutter/material.dart';
import '../core/colors.dart';

enum BadgeType {
  pending,
  active,
  recruit,
  rejected,
  teal,
  draft,
}

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeType type;

  const StatusBadge({
    super.key,
    required this.label,
    required this.type,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;

    switch (type) {
      case BadgeType.pending:
        bg = AppColors.orangeBg;
        fg = const Color(0xFFB15C0C);
        break;
      case BadgeType.active:
        bg = AppColors.successBg;
        fg = AppColors.success;
        break;
      case BadgeType.recruit:
        bg = AppColors.recruitBlue;
        fg = AppColors.primary;
        break;
      case BadgeType.rejected:
        bg = AppColors.dangerBg;
        fg = AppColors.danger;
        break;
      case BadgeType.teal:
        bg = AppColors.tealBg;
        fg = AppColors.teal;
        break;
      case BadgeType.draft:
        bg = AppColors.draftGrey;
        fg = AppColors.muted;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: fg,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
