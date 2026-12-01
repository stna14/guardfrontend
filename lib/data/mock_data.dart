import '../domain/models/job.dart';
import '../domain/models/application.dart';
import '../domain/models/document.dart';

class MockData {
  static List<Job> getJobs() {
    return [
      Job(
        id: 'job_1',
        title: 'Long-Haul Truck Driver',
        company: 'Al-Fahad Logistics',
        location: 'Dubai, UAE',
        country: 'UAE',
        category: 'Logistics & Freight',
        deadline: '20 Aug',
        vacancies: 50,
        description:
            'Operate heavy goods vehicles for scheduled freight routes across the UAE. Responsible for pre-trip inspections, safe loading practices, and timely delivery. Working environment includes long-distance highway driving and depot-based logistics support.',
        requirements_description:
            'Valid Heavy Truck Driving Licence (Class C). NIDA National ID card. Valid Passport (min. 12 months remaining). Minimum 3 years experience in heavy truck driving. Clean driving record.',
        isSaved: true,
      ),
      Job(
        id: 'job_2',
        title: 'VIP / Executive Chauffeur',
        company: 'Royal Transports Corp',
        location: 'Riyadh, Saudi Arabia',
        country: 'Saudi Arabia',
        category: 'Corporate & Executive',
        deadline: '15 Aug',
        vacancies: 15,
        description:
            'Provide high-standard transportation services for corporate executives and VIP guests in luxury vehicles. Professional etiquette, confidentiality, and smooth driving skills required.',
        requirements_description:
            'Light Vehicle Driving Licence. English fluency preferred. Punctual and professional demeanor.',
        isSaved: false,
      ),
      Job(
        id: 'job_3',
        title: 'Fuel Tanker Driver',
        company: 'Gulf Energy Logistics',
        location: 'Doha, Qatar',
        country: 'Qatar',
        category: 'Logistics & Freight',
        deadline: '2 Sep',
        vacancies: 25,
        description:
            'Safely haul petroleum and hazardous liquid fuels across commercial fueling terminals. Requires Hazmat compliance training and meticulous safety adherence.',
        requirements_description:
            'Heavy Vehicle Driving Licence. Hazardous Goods handling certificate. Minimum 5 years driving experience.',
        isSaved: false,
      ),
      Job(
        id: 'job_4',
        title: 'Airport Shuttle Driver',
        company: 'Emirates Aviation Transport',
        location: 'Dubai, UAE',
        country: 'UAE',
        category: 'Passenger Transport',
        deadline: '28 Aug',
        vacancies: 30,
        description:
            'Transport passengers and flight crews between airport terminals and hotels. Punctuality, customer service mindset, and smooth bus/van operation required.',
        requirements_description:
            'Bus/Passenger Driving Licence. Good communication skills. Clean criminal record.',
        isSaved: false,
      ),
      Job(
        id: 'job_5',
        title: 'Heavy Equipment Operator',
        company: 'Mwanza Mining & Earthworks',
        location: 'Mwanza, Tanzania',
        country: 'Tanzania',
        category: 'Construction & Mining',
        deadline: '10 Aug',
        vacancies: 10,
        description:
            'Operate excavators, bulldozers, and heavy earthmoving equipment at open-pit mining sites. Heavy machinery maintenance knowledge is a bonus.',
        requirements_description:
            'Plant Operator Certificate. Class G Driving Licence. Minimum 3 years site machinery experience.',
        isSaved: false,
      ),
      Job(
        id: 'job_6',
        title: 'Delivery Driver',
        company: 'Express Courier TZ',
        location: 'Dar es Salaam, Tanzania',
        country: 'Tanzania',
        category: 'Delivery & Courier',
        deadline: '8 Aug',
        vacancies: 40,
        description:
            'Deliver retail parcels and business documents across Dar es Salaam metro area. Requires light commercial van experience.',
        requirements_description:
            'Class B Driving Licence. Knowledge of Dar es Salaam roads. Smartphone operation.',
        isSaved: false,
      ),
      Job(
        id: 'job_7',
        title: 'Ambulance Driver',
        company: 'Red Crescent Medical Services',
        location: 'Abu Dhabi, UAE',
        country: 'UAE',
        category: 'Emergency Service',
        deadline: '22 Aug',
        vacancies: 12,
        description:
            'Emergency response vehicle driver responsible for safe, rapid transport of medical personnel and patients. First Aid certification preferred.',
        requirements_description:
            'Valid Driving Licence. Defensive Driving Certificate. Clean accident history.',
        isSaved: false,
      ),
      Job(
        id: 'job_8',
        title: 'Hazardous Goods Driver',
        company: 'PetroChem Logistics',
        location: 'Doha, Qatar',
        country: 'Qatar',
        category: 'Specialized Vehicle',
        deadline: '30 Aug',
        vacancies: 8,
        description:
            'Transport chemical materials and pressurized gas cylinders under international safety protocols.',
        requirements_description:
            'Class C Heavy Licence. Specialized Hazmat Certification.',
        isSaved: true,
      ),
      Job(
        id: 'job_9',
        title: 'Forklift Operator',
        company: 'Global Freight Hub',
        location: 'Abu Dhabi, UAE',
        country: 'UAE',
        category: 'Industrial & Warehouse',
        deadline: '18 Aug',
        vacancies: 20,
        description:
            'Operate warehouse forklifts to stack, load, and move palletized cargo inside distribution centers.',
        requirements_description:
            'Forklift Operator Certificate. 1+ year experience.',
        isSaved: false,
      ),
      Job(
        id: 'job_10',
        title: 'Agricultural Driver',
        company: 'Kilimo Estates',
        location: 'Arusha, Tanzania',
        country: 'Tanzania',
        category: 'Agricultural',
        deadline: '14 Aug',
        vacancies: 15,
        description:
            'Operate farm tractors, harvesters, and crop transportation trucks across agricultural estates in Arusha.',
        requirements_description:
            'Tractor & Heavy Machinery Licence. 2+ years farm machinery experience.',
        isSaved: false,
      ),
    ];
  }

  // ============================================================
  // MOCK APPLICATIONS (unchanged)
  // ============================================================
  static List<ApplicationItem> getApplications() {
    return [
      ApplicationItem(
        id: 'app_1',
        referenceNumber: 'APP-2026-00482',
        jobId: 'job_1',
        jobTitle: 'Long-Haul Truck Driver',
        location: 'Dubai, UAE',
        appliedDate: '31 Jul 2026',
        status: ApplicationStatus.underReview,
      ),
      ApplicationItem(
        id: 'app_2',
        referenceNumber: 'APP-2026-00461',
        jobId: 'job_4',
        jobTitle: 'Airport Shuttle Driver',
        location: 'Doha, Qatar',
        appliedDate: '26 Jul 2026',
        status: ApplicationStatus.submitted,
      ),
      ApplicationItem(
        id: 'app_3',
        referenceNumber: 'APP-2026-00390',
        jobId: 'job_2',
        jobTitle: 'VIP / Executive Chauffeur',
        location: 'Riyadh, Saudi Arabia',
        appliedDate: '14 Jul 2026',
        status: ApplicationStatus.accepted,
      ),
      ApplicationItem(
        id: 'app_4',
        referenceNumber: 'APP-2026-00287',
        jobId: 'job_6',
        jobTitle: 'Delivery Driver',
        location: 'Dar es Salaam, TZ',
        appliedDate: '02 Jun 2026',
        status: ApplicationStatus.failed,
      ),
    ];
  }

  // ============================================================
  // MOCK DOCUMENTS (unchanged)
  // ============================================================
  static List<UserDocument> getDocuments() {
    return [
      UserDocument(
        id: 'doc_1',
        title: 'Driving Licence',
        fileName: 'licence_class_c.pdf',
        details: 'Class C — Heavy Truck · Exp. 12 Mar 2028',
        status: DocumentStatus.verified,
      ),
      UserDocument(
        id: 'doc_2',
        title: 'National ID (NIDA)',
        fileName: 'nida_front_back.jpg',
        details: 'NIDA: 19850623-00001-00001',
        status: DocumentStatus.verified,
      ),
      UserDocument(
        id: 'doc_3',
        title: 'Passport',
        fileName: 'passport_copy.pdf',
        details: 'Passport: AB1234567 · Exp. 14 Mar 2029',
        status: DocumentStatus.pendingReview,
      ),
      UserDocument(
        id: 'doc_4',
        title: 'Curriculum Vitae',
        fileName: 'cv_ahmed_hassan.pdf',
        details: 'CV updated July 2026',
        status: DocumentStatus.verified,
      ),
      UserDocument(
        id: 'doc_5',
        title: 'Medical Certificate',
        fileName: 'Not uploaded',
        details: 'Required before employment contract signing',
        status: DocumentStatus.requiredLater,
      ),
      UserDocument(
        id: 'doc_6',
        title: 'Police Clearance',
        fileName: 'police_clearance.pdf',
        details: 'Good conduct certificate',
        status: DocumentStatus.pendingReview,
      ),
    ];
  }

}