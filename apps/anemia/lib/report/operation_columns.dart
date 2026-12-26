import 'package:intl/intl.dart';

/// The columns of the operations table in the PDF report.
const operationHeaders = ['Date', 'Input', 'Result', 'Confidence'];

List<String> operationRow(dynamic operation) => [
  formatDate(operation['createdAt']),
  '${operation['inputType'] ?? ''}',
  '${operation['result'] ?? ''}',
  formatPercent(operation['probability']),
];

String formatDate(dynamic value) {
  final date = DateTime.tryParse('$value');
  return date == null ? 'N/A' : DateFormat('dd/MM/yyyy HH:mm').format(date.toLocal());
}

String formatPercent(dynamic value) =>
    value is num ? '${(value * 100).toStringAsFixed(1)}%' : 'N/A';
