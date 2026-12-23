import 'package:flutter/material.dart';
import '../../domain/models/job.dart';
import '../core/colors.dart';

class JobListItem extends StatelessWidget {
  final Job job;
  final VoidCallback onTap;

  const JobListItem({
    super.key,
    required this.job,
    required this.onTap,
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

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(19, 26, 51, 0.04),
                blurRadius: 2,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  _getCategoryIcon(job.category),
                  size: 20,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: 12,
                          color: AppColors.muted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '${job.location} · ${job.category}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Deadline ${job.deadline} · ${job.vacancies} vacancies',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.faint,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (job.requiredSkills.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        'Preferred skills: ${job.requiredSkills.take(3).join(', ')}'
                        '${job.requiredSkills.length > 3 ? ' +${job.requiredSkills.length - 3}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: AppColors.faint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
