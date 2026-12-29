import 'package:intl/intl.dart';

import '../services/api.dart';

/// One saved operation of a visit, or the result of a test that is not saved.
class Prediction {
  Prediction.fromJson(this.data)
    : patientId = data['patientId'] ?? '',
      patientName = data['patientName'] ?? '',
      visitId = data['visitId'] ?? '',
      operationId = data['operationId'] ?? '',
      result = data['result'] ?? 'Unknown',
      probability = (data['probability'] as num?)?.toDouble() ?? 0,
      createdAt = DateTime.tryParse(data['createdAt'] ?? '')?.toLocal() ?? DateTime.now(),
      inputType = data['inputType'] ?? 'Unknown';

  final Map<String, dynamic> data;
  final String patientId;
  final String patientName;
  final String visitId;
  final String operationId;
  final String result;
  final double probability;
  final DateTime createdAt;
  final String inputType;

  bool get isMegaloblastic => result != 'Not megaloblastic';
  bool get isTest => patientId.isEmpty;
  String get formattedDate => DateFormat('MMM d, yyyy - h:mm a').format(createdAt);
  String get formattedProbability => '${(probability * 100).toStringAsFixed(1)}%';

  /// All predictions of the doctor, newest first.
  static Future<List<Prediction>> loadAll() async {
    final data = await Api.get('/predictions');
    final predictions = [
      for (final json in data['predictions']) Prediction.fromJson(json as Map<String, dynamic>),
    ];
    return predictions..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}
