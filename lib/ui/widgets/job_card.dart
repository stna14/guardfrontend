import 'package:flutter/material.dart';
import '../../domain/models/job.dart';
import '../core/colors.dart';

class JobCard extends StatelessWidget {
  final Job job;
  final VoidCallback onTap;
  final VoidCallback onSaveToggle;

  const JobCard({
    super.key,
    required this.job,
    required this.onTap,
    required this.onSaveToggle,
  });

  IconData _getCategoryIcon(String cat) {
    final lower = cat.toLowerCase();
    if (lower.contains('corporate') || lower.contains('chauffeur')) {
      return Icons.directions_car_rounded;
    } else if (lower.contains('passenger') || lower.contains('bus')) {
      return Icons.directions_bus_rounded;
    } else if (lower.contains('delivery') || lower.contains('courier')) {
      return Icons.local_shipping_rounded;
    } else if (lower.contains('construction') || lower.contains('tools')) {
      return Icons.construction_rounded;
    } else if (lower.contains('emergency') || lower.contains('cross')) {
      return Icons.medical_services_rounded;
    } else if (lower.contains('agricultural') || lower.contains('tractor')) {
      return Icons.agriculture_rounded;
    } else if (lower.contains('specialized') || lower.contains('hazmat')) {
      return Icons.warning_rounded;
    }
    return Icons.local_shipping_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final isOrangeTheme = job.id.hashCode % 2 == 1;
    final iconBg = isOrangeTheme ? AppColors.orangeBg : AppColors.tealBg;
    final iconColor = isOrangeTheme ? AppColors.orange : AppColors.teal;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: const Color.fromRGBO(19, 26, 51, 0.04),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    _getCategoryIcon(job.category),
                    size: 18,
                    color: iconColor,
                  ),
                ),
                GestureDetector(
                  onTap: onSaveToggle,
                  child: Icon(
                    job.isSaved ? Icons.bookmark : Icons.bookmark_border,
                    size: 20,
                    color: job.isSaved ? AppColors.orange : AppColors.faint,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              job.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.text,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                  Icon(
                  Icons.location_on_outlined,
                  size: 12,
                    color: AppColors.muted,
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    job.location,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: job.employmentType == 'part_time'
                        ? AppColors.orangeBg
                        : AppColors.recruitBlue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    job.employmentTypeDisplay,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: job.employmentType == 'part_time'
                          ? AppColors.orange
                          : AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
            if (job.requiredSkills.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text(
                'Preferred: ${job.requiredSkills.take(2).join(', ')}'
                '${job.requiredSkills.length > 2 ? ' +${job.requiredSkills.length - 2}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Deadline ${job.deadline}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.faint,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${job.vacancies} open',
                    style: const TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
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
