import 'dart:convert';

class Job {
  final String id;
  final String title;
  final String company;
  final String location;
  final String country;
  final String category;
  final String deadline;
  final int vacancies;
  final String description;
  final String? requirements_description;
  final String employmentType;
  final List<String> requiredSkills;

  bool isSaved;

  Job({
    required this.id,
    required this.title,
    required this.company,
    required this.location,
    required this.country,
    required this.category,
    required this.deadline,
    required this.vacancies,
    required this.description,
    this.requirements_description,
    this.employmentType = 'full_time',
    this.requiredSkills = const [],
    this.isSaved = false,
  });

  static List<String> _parseSkillNames(dynamic value) {
    if (value is! List) return const [];
    return value
        .map((skill) {
          if (skill is Map) {
            return (skill['name'] ?? skill['skill_name'] ?? '').toString();
          }
          return skill.toString();
        })
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      company: json['company_name'] ?? '',
      location: json['location'] ?? '',
      country: json['country_name'] ?? '',
      category: json['driver_category_name'] ?? '',
      deadline: json['application_deadline'] ?? '',
      vacancies: json['remaining_vacancies'] ?? 0,
      description: json['job_summary'] ?? '',
      requirements_description: json['requirements_description'],
      employmentType: json['employment_type'] ?? 'full_time',
      requiredSkills: _parseSkillNames(
        json['required_skills'] ?? json['requiredSkills'],
      ),
      isSaved: json['is_saved'] ?? false,
    );
  }

  String get employmentTypeDisplay =>
      employmentType == 'part_time' ? 'Part Time' : 'Full Time';
}
