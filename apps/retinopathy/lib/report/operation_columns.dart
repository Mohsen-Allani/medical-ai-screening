import 'package:intl/intl.dart';

/// The columns of the operations table in the PDF report.
const operationHeaders = ['Date', 'Left eye', 'Right eye', 'Result', 'Confidence'];

List<String> operationRow(dynamic operation) => [
  formatDate(operation['createdAt']),
  formatStage(operation['leftEyeStage']),
  formatStage(operation['rightEyeStage']),
  '${operation['result'] ?? ''}',
  formatPercent(operation['probability']),
];

String formatStage(dynamic stage) => stage == null ? 'Not analysed' : 'Stage $stage';

String formatDate(dynamic value) {
  final date = DateTime.tryParse('$value');
  return date == null ? 'N/A' : DateFormat('dd/MM/yyyy HH:mm').format(date.toLocal());
}

String formatPercent(dynamic value) =>
    value is num ? '${(value * 100).toStringAsFixed(1)}%' : 'N/A';
