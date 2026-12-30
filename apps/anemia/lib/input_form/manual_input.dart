import 'dart:convert';

import 'package:csv/csv.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../services/api.dart';
import '../services/blood_prediction.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/messages.dart';

/// Predicts from values typed by hand. Without a patient, this is the test mode.
class ManualInputScreen extends StatefulWidget {
  const ManualInputScreen({super.key, this.patientId, this.visitId});

  final String? patientId;
  final String? visitId;

  @override
  State<ManualInputScreen> createState() => _ManualInputScreenState();
}

class _ManualInputScreenState extends State<ManualInputScreen> {
  /// Column names expected by the model (kept as in the lab's dataset) and their labels.
  static const _columns = {
    'CARENCE_B12': 'B12 deficiency (CARENCE_B12)',
    'DG': 'Diagnosis (DG)',
    'VGM': 'Mean corpuscular volume (VGM)',
    'VS': 'Sedimentation rate (VS)',
    'BIERMER': 'Biermer disease (BIERMER)',
    'TSH': 'TSH',
    'Frottis_sanguin': 'Blood smear (Frottis_sanguin)',
    'réticulocytes': 'Reticulocytes, per mm³',
    'B12': 'Vitamin B12',
    'TCMH': 'Mean corpuscular hemoglobin (TCMH)',
    'CRP': 'C-reactive protein (CRP)',
    'LDH': 'LDH',
    'Ht': 'Hematocrit (Ht)',
    'date_dg': 'Year of diagnosis (date_dg)',
    'RDW': 'Red cell distribution width (RDW)',
    'origine': 'Origin (origine)',
    'température': 'Temperature',
    'Hb': 'Hemoglobin (Hb)',
    'BT': 'Total bilirubin (BT)',
    'ASAT': 'AST (ASAT)',
    'Pqt': 'Platelets (Pqt), per mm³',
    'PNN': 'Neutrophils (PNN), per mm³',
    'Ly': 'Lymphocytes (Ly), per mm³',
    'GB': 'White blood cells (GB), per mm³',
    'GR': 'Red blood cells (GR)',
    'créat': 'Creatinine (créat)',
  };

  final _formKey = GlobalKey<FormState>();
  final _controllers = {for (final column in _columns.keys) column: TextEditingController()};
  final List<Map<String, String>> _optionalFields = [];
  bool _isLoading = false;

  bool get _isTestMode => widget.patientId == null;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _sendForPrediction() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      // French keyboards write 8,6 where the model expects 8.6.
      final inputs = _controllers.map(
        (column, field) => MapEntry(column, field.text.trim().replaceAll(',', '.')),
      );
      final csv = const ListToCsvConverter().convert([
        inputs.keys.toList(),
        inputs.values.toList(),
      ]);
      final prediction = await predictFromCsv(
        utf8.encode(csv),
        inputType: 'Manual',
        inputs: inputs,
        optionalFields: {
          for (final field in _optionalFields)
            if (field['label']!.isNotEmpty) field['label']!: field['value']!,
        },
        patientId: widget.patientId,
        visitId: widget.visitId,
      );
      if (!mounted) return;
      await context.push('/prediction', extra: prediction);
      if (mounted && prediction.isTest) await leaveAfterLastTrial(context);
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isTestMode ? 'Test Mode - Manual Entry' : 'Manual Data Entry',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.teal[200],
        leading: const CustomBackButton(fallbackRoute: '/home-patient'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Image.asset('assets/login-logo.png', height: 150, width: 150),
                const SizedBox(height: 20),
                const Text(
                  'Manual data entry',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.teal),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enter the blood values to get a prediction.',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                for (final column in _columns.entries)
                  _buildTextField(_controllers[column.key]!, column.value),
                const SizedBox(height: 20),
                const Text(
                  'Optional fields: not used for the result, but useful for improving the model.',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final field in _optionalFields) _buildOptionalField(field),
                TextButton.icon(
                  onPressed: () => setState(() => _optionalFields.add({'label': '', 'value': ''})),
                  icon: const Icon(Icons.add),
                  label: const Text('Add an optional field'),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _sendForPrediction,
                  icon: _isLoading
                      ? const SizedBox.square(dimension: 24, child: CircularProgressIndicator())
                      : const Icon(Icons.send, size: 24),
                  label: const Text(
                    'Get prediction',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                    backgroundColor: Colors.teal[200],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 5,
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          filled: true,
          fillColor: Colors.grey[100],
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        validator: (value) =>
            value == null || value.trim().isEmpty ? 'This field is required' : null,
      ),
    );
  }

  Widget _buildOptionalField(Map<String, String> field) {
    return Row(
      key: ObjectKey(field),
      children: [
        Expanded(
          child: TextFormField(
            decoration: const InputDecoration(labelText: 'Label'),
            onChanged: (text) => field['label'] = text.trim(),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextFormField(
            decoration: const InputDecoration(labelText: 'Value'),
            onChanged: (text) => field['value'] = text.trim(),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.delete, color: Colors.red),
          tooltip: 'Remove',
          onPressed: () => setState(() => _optionalFields.remove(field)),
        ),
      ],
    );
  }
}
