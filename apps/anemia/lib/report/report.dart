import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/patient.dart';
import 'operation_columns.dart';

/// Creates the PDF report of a patient and opens the share dialog.
Future<void> sharePatientReport(String patientId) async {
  final patient = await Patient.load(patientId);
  final bold = pw.TextStyle(fontWeight: pw.FontWeight.bold);
  final title = pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold);

  final pdf = pw.Document();
  pdf.addPage(
    pw.MultiPage(
      build: (context) => [
        pw.Header(
          level: 0,
          child: pw.Text(
            'Medical Report',
            style: pw.TextStyle(fontSize: 28, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.Text('Screening results. They do not replace a medical diagnosis.'),
        pw.SizedBox(height: 16),
        pw.Text('Patient information', style: title),
        pw.Divider(),
        pw.Bullet(text: 'Full name: ${patient.name}'),
        pw.Bullet(text: 'Patient ID: ${patient.id}'),
        pw.Bullet(text: 'Date of birth: ${patient.birthDate ?? 'N/A'}'),
        pw.Bullet(text: 'National ID: ${patient.nationalId ?? 'N/A'}'),
        pw.Bullet(text: 'Gender: ${patient.gender ?? 'N/A'}'),
        pw.Bullet(text: 'Phone: ${patient.phoneNumber ?? 'N/A'}'),
        pw.SizedBox(height: 24),
        pw.Text('Visit history', style: title),
        pw.Divider(),
        for (final visit in patient.visits) ...[
          pw.Text('Visit of ${formatDate(visit['createdAt'])}', style: bold),
          pw.SizedBox(height: 8),
          if ((visit['operations'] as List).isEmpty)
            pw.Text(
              'No operation saved for this visit.',
              style: pw.TextStyle(fontStyle: pw.FontStyle.italic),
            )
          else
            pw.TableHelper.fromTextArray(
              headers: operationHeaders,
              data: [for (final operation in visit['operations']) operationRow(operation)],
              headerStyle: bold.copyWith(color: const PdfColor.fromInt(0xFF1976D2)),
              headerDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFE3F2FD)),
              cellHeight: 24,
              cellAlignment: pw.Alignment.center,
            ),
          pw.SizedBox(height: 16),
        ],
      ],
    ),
  );
  await Printing.sharePdf(bytes: await pdf.save(), filename: 'report_${patient.id}.pdf');
}
