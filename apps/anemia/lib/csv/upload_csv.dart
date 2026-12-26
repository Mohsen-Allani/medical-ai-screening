import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api.dart';
import '../services/blood_prediction.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/messages.dart';

/// Predicts from a CSV file. Without a patient, this is the test mode.
class CsvPickerScreen extends StatefulWidget {
  const CsvPickerScreen({super.key, this.patientId, this.visitId});

  final String? patientId;
  final String? visitId;

  @override
  State<CsvPickerScreen> createState() => _CsvPickerScreenState();
}

class _CsvPickerScreenState extends State<CsvPickerScreen> {
  Uint8List? _fileBytes;
  String _fileName = 'No file selected';
  String _fileSize = '0 KB';
  String _status = 'Ready to upload';
  String? _error;
  bool _isLoading = false;

  Future<void> _pickFile() async {
    final picked = await FilePicker.platform.pickFiles(withData: true);
    if (picked == null || !mounted) return;
    final file = picked.files.single;
    if (!file.name.toLowerCase().endsWith('.csv')) {
      return showMessage(context, 'Please select a CSV file.');
    }
    setState(() {
      _fileBytes = file.bytes;
      _fileName = file.name;
      _fileSize = '${(file.size / 1024).toStringAsFixed(2)} KB';
      _status = 'File selected';
      _error = null;
    });
  }

  /// Reads the first data row as {column: value}.
  Map<String, String> _firstRow(Uint8List bytes) {
    final text = utf8.decode(bytes, allowMalformed: true).replaceAll('\r\n', '\n');
    final rows = const CsvToListConverter(eol: '\n', shouldParseNumbers: false).convert(text);
    if (rows.length < 2) throw const ApiException('The CSV file has no data row');
    return {
      for (var i = 0; i < rows[0].length; i++)
        '${rows[0][i]}'.trim(): i < rows[1].length ? '${rows[1][i]}' : '',
    };
  }

  Future<void> _getPrediction() async {
    final bytes = _fileBytes;
    if (bytes == null) return showMessage(context, 'Please select a CSV file first');

    setState(() {
      _isLoading = true;
      _status = 'Uploading...';
      _error = null;
    });
    try {
      final prediction = await predictFromCsv(
        bytes,
        inputType: 'CSV',
        inputs: _firstRow(bytes),
        patientId: widget.patientId,
        visitId: widget.visitId,
      );
      if (!mounted) return;
      setState(() => _status = 'Done');
      await context.push('/prediction', extra: prediction);
      if (mounted && prediction.isTest) await leaveAfterLastTrial(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _status = 'Error';
        _error = error.message;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: Theme.of(context).cardColor,
        appBar: AppBar(
          backgroundColor: Theme.of(context).primaryColor,
          elevation: 2,
          leading: CustomBackButton(fallbackRoute: '/home-patient', color: Colors.white),
          title: Text(
            widget.patientId == null ? 'Test Mode - Upload CSV' : 'Upload CSV File',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 32),
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    boxShadow: const [
                      BoxShadow(blurRadius: 4, color: Color(0x20000000), offset: Offset(0, 2)),
                    ],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300, width: 2),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(Icons.upload_file, color: Colors.grey.shade600, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          'Choose the CSV file with the blood values',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _pickFile,
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size(150, 40),
                            padding: const EdgeInsets.all(8),
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            textStyle: Theme.of(
                              context,
                            ).textTheme.titleSmall?.copyWith(color: Colors.white),
                          ),
                          child: const Text('Browse Files'),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 24.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Text(
                              'File Details',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300, width: 1),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.max,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'File Name:',
                                          style: Theme.of(context).textTheme.bodyMedium,
                                        ),
                                        Text(
                                          _fileName,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisSize: MainAxisSize.max,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'File Size:',
                                          style: Theme.of(context).textTheme.bodyMedium,
                                        ),
                                        Text(
                                          _fileSize,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisSize: MainAxisSize.max,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Status:',
                                          style: Theme.of(context).textTheme.bodyMedium,
                                        ),
                                        Text(
                                          _status,
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 32.0),
                  child: Container(
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      boxShadow: const [
                        BoxShadow(blurRadius: 4, color: Color(0x33000000), offset: Offset(0, 2)),
                      ],
                      gradient: LinearGradient(
                        colors: [Theme.of(context).primaryColor, const Color(0xFF39D2C0)],
                        stops: const [0, 1],
                        begin: const AlignmentDirectional(1, 1),
                        end: const AlignmentDirectional(-1, -1),
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _getPrediction,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        padding: const EdgeInsets.all(8),
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        textStyle: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(color: Colors.white),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Get Prediction'),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Text(
                    'Supported file format: CSV only',
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.labelMedium?.copyWith(color: Colors.grey.shade600),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 20),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: 1.0,
                    child: Card(
                      elevation: 5,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Icon(Icons.error, color: Colors.red, size: 30),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _error!,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
