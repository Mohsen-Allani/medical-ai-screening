import '../services/api.dart';

/// The signed-in doctor, as the server knows them.
class Doctor {
  Doctor.fromJson(Map<String, dynamic> json)
    : email = json['email'] ?? '',
      fullName = json['full_name'] ?? '',
      status = json['status'] ?? 'pending',
      trialCount = json['trial_count'] ?? 0;

  /// Predictions that a doctor can make before being approved. Same value as on the server.
  static const freeTrials = 5;

  final String email;
  final String fullName;
  final String status;
  final int trialCount;

  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  int get trialsLeft => (freeTrials - trialCount).clamp(0, freeTrials);

  static Future<Doctor> load() async => Doctor.fromJson(await Api.post('/get_doctor_info'));
}
