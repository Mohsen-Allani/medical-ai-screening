import '../services/api.dart';

class Patient {
  Patient.fromJson(Map<String, dynamic> json)
    : id = json['patientId'],
      name = json['name'],
      age = int.tryParse('${json['age']}') ?? 0,
      birthDate = json['birthDate'],
      phoneNumber = json['phoneNumber'],
      nationalId = json['nationalId'],
      gender = json['gender'],
      deletedAt = DateTime.tryParse(json['deletedAt'] ?? '')?.toLocal(),
      visits = List<Map<String, dynamic>>.from(json['visits'] ?? []);

  final String id;
  final String name;
  final int age;
  final String? birthDate;
  final String? phoneNumber;
  final String? nationalId;
  final String? gender;
  final DateTime? deletedAt;
  final List<Map<String, dynamic>> visits;

  static Future<List<Patient>> loadAll({bool trashed = false}) async {
    final List data = await Api.post(trashed ? '/get_trashed_patients' : '/get_patients');
    return data.map((json) => Patient.fromJson(json)).toList();
  }

  static Future<Patient> load(String id) async {
    return (await loadAll()).firstWhere(
      (patient) => patient.id == id,
      orElse: () => throw const ApiException('Patient not found'),
    );
  }

  /// Age in years for a date written as YYYY-MM-DD.
  static int ageFrom(String birthDate) {
    final birth = DateTime.parse(birthDate);
    final today = DateTime.now();
    final hadBirthday =
        today.month > birth.month || (today.month == birth.month && today.day >= birth.day);
    return today.year - birth.year - (hadBirthday ? 0 : 1);
  }
}
