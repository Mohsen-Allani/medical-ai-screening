import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../models/doctor.dart';
import '../services/api.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/messages.dart';

/// The photo and the analysis of one eye.
class _Eye {
  _Eye(this.key, this.label);

  /// Prefix of the fields sent to the server.
  final String key;
  final String label;

  Uint8List? photo;
  String fileName = '';
  bool isLoading = false;
  int? stage;
  double confidence = 0;
  String? error;

  bool get isSick => (stage ?? 0) > 0;
  bool get isAnalysed => stage != null;
}

/// Grades the photo of each eye. Without a patient, this is the demo mode.
class ImagePredictionScreen extends StatefulWidget {
  const ImagePredictionScreen({super.key, this.patientId, this.visitId});

  final String? patientId;
  final String? visitId;

  @override
  State<ImagePredictionScreen> createState() => _ImagePredictionScreenState();
}

class _ImagePredictionScreenState extends State<ImagePredictionScreen> {
  final _eyes = [_Eye('leftEye', 'Left eye'), _Eye('rightEye', 'Right eye')];
  bool _isSaving = false;

  bool get _isDemo => widget.patientId == null;
  bool get _isAnalysing => _eyes.any((eye) => eye.isLoading);
  Iterable<_Eye> get _analysedEyes => _eyes.where((eye) => eye.isAnalysed);

  Future<void> _pickPhoto(_Eye eye) async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final photo = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      eye.photo = photo;
      eye.fileName = picked.name;
      eye.stage = null;
      eye.error = null;
    });
  }

  Future<void> _analyse(_Eye eye) async {
    final photo = eye.photo;
    if (photo == null) {
      setState(() => eye.error = 'Please select an image.');
      return;
    }
    setState(() {
      eye.isLoading = true;
      eye.stage = null;
      eye.error = null;
    });
    try {
      final result = await Api.upload('/predict_image', 'image', photo, eye.fileName);
      if (!mounted) return;
      setState(() {
        eye.stage = result['stage'];
        eye.confidence = (result['confidence'] as num).toDouble();
      });
      if (_isDemo) await _warnAfterLastTrial();
    } on ApiException catch (error) {
      if (mounted) setState(() => eye.error = error.message);
    } finally {
      if (mounted) setState(() => eye.isLoading = false);
    }
  }

  Future<void> _warnAfterLastTrial() async {
    final doctor = await Doctor.load();
    if (mounted && !doctor.isApproved && doctor.trialsLeft == 0) {
      showMessage(context, 'This was your last trial. Your account must be approved to continue.');
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      final body = <String, dynamic>{
        'patientId': widget.patientId,
        'visitId': widget.visitId,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
      };
      for (final eye in _analysedEyes) {
        final image = await Api.upload('/save_image', 'image', eye.photo!, eye.fileName);
        body['${eye.key}Stage'] = eye.stage;
        body['${eye.key}Confidence'] = eye.confidence;
        body['${eye.key}FileUrl'] = image['file_url'];
      }
      await Api.post('/save_prediction', body);
      if (!mounted) return;
      showMessage(context, 'Results saved');
      context.go('/history');
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        leading: CustomBackButton(
          fallbackRoute: _isDemo ? '/home-patient' : '/search-patient',
          color: Colors.white,
        ),
        backgroundColor: Theme.of(context).primaryColor,
        title: Text(
          _isDemo ? 'Analysis demo' : 'Retinopathy analysis',
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 22, color: Colors.white),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            spacing: 24,
            children: [
              for (final eye in _eyes) _buildEyeCard(eye),
              if (_analysedEyes.isNotEmpty) _buildSummaryCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Card(
      color: Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          spacing: 16,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }

  Widget _buildEyeCard(_Eye eye) {
    final primaryColor = Theme.of(context).primaryColor;
    final photo = eye.photo;
    return _buildCard([
      Text(
        eye.label,
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20, color: primaryColor),
      ),
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 200,
          color: const Color(0xFFEFEFEF),
          child: photo == null
              ? const Icon(Icons.image_not_supported, color: Colors.grey)
              : Image.memory(photo, fit: BoxFit.cover),
        ),
      ),
      Center(
        child: OutlinedButton.icon(
          onPressed: eye.isLoading ? null : () => _pickPhoto(eye),
          icon: const Icon(Icons.photo_library, size: 22),
          label: const Text('Gallery', style: TextStyle(fontSize: 16)),
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryColor,
            side: BorderSide(color: primaryColor, width: 2),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      _buildMainButton(
        'Analyse ${eye.label.toLowerCase()}',
        isLoading: eye.isLoading,
        onPressed: () => _analyse(eye),
      ),
      if (eye.isAnalysed || eye.error != null) _buildResult(eye),
    ]);
  }

  Widget _buildResult(_Eye eye) {
    final hasError = eye.error != null;
    final color = hasError || eye.isSick ? Colors.red : Colors.green;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        children: [
          Icon(
            hasError
                ? Icons.error
                : eye.isSick
                ? Icons.warning_amber_rounded
                : Icons.check_circle,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              eye.error ?? _describe(eye),
              style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  String _describe(_Eye eye) =>
      'Stage ${eye.stage} (${(eye.confidence * 100).toStringAsFixed(1)}% confidence)';

  Widget _buildSummaryCard() {
    final isSick = _analysedEyes.any((eye) => eye.isSick);
    return _buildCard([
      const Text(
        'Analysis summary',
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 20, color: Color(0xFF008080)),
      ),
      for (final eye in _eyes)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${eye.label}:', style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(
              eye.isAnalysed ? 'Stage ${eye.stage}' : 'Not analysed',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: !eye.isAnalysed
                    ? Colors.grey
                    : eye.isSick
                    ? Colors.red
                    : Colors.green,
              ),
            ),
          ],
        ),
      const Divider(color: Color(0xFFE0E0E0)),
      Text(
        isSick
            ? 'Notes for the doctor: a stage above 0 was found, specialist care is recommended.\n'
                  '- Compare this automatic result with the clinical examination.\n'
                  '- Adapt the care to the context of the patient.'
            : 'Notes for the doctor: no sign of retinopathy was found.\n'
                  '- Confirm the absence of clinical signs during the examination.',
        style: const TextStyle(height: 1.5),
      ),
      if (!_isDemo)
        _buildMainButton(
          'Save results',
          isLoading: _isSaving,
          onPressed: _isAnalysing ? null : _save,
        ),
    ]);
  }

  Widget _buildMainButton(
    String label, {
    required bool isLoading,
    required VoidCallback? onPressed,
  }) {
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: const [BoxShadow(blurRadius: 4, color: Color(0x33000000), offset: Offset(0, 2))],
        gradient: LinearGradient(colors: [const Color(0xFF39D2C0), Theme.of(context).primaryColor]),
        borderRadius: BorderRadius.circular(8),
      ),
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(double.infinity, 50),
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          shadowColor: Colors.transparent,
        ),
        child: isLoading
            ? const SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(color: Colors.white),
              )
            : Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
