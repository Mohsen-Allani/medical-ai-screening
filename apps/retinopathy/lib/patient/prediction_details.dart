import 'package:flutter/material.dart';

import '../models/prediction.dart';
import '../widgets/custom_back_button.dart';

class PredictionDetailsPage extends StatelessWidget {
  const PredictionDetailsPage({super.key, required this.prediction});

  final Prediction prediction;

  @override
  Widget build(BuildContext context) {
    final isNotSick = !prediction.isSick;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        // Hidden by the gradient, but Android reads it to choose dark status bar icons.
        backgroundColor: const Color(0xFFE3F2FD),
        elevation: 0,
        leading: CustomBackButton(fallbackRoute: '/home-patient'),
        title: const Text(
          'Prediction details',
          style: TextStyle(
            color: Color(0xFFEF0000),
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFFE3F2FD), Color(0xFFF8FAFC)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Summary Card
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                shadowColor: Colors.black.withValues(alpha: 0.1),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFFFFF), Color(0xFFF9FAFB)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    prediction.isTest
                                        ? 'Test prediction'
                                        : 'Patient: ${prediction.patientName}',
                                    style: const TextStyle(
                                      color: Color(0xFF1E293B),
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    prediction.isTest
                                        ? 'Not saved'
                                        : 'Visit ID: ${prediction.visitId}',
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: isNotSick
                                      ? [const Color(0xFF34D399), const Color(0xFF10B981)]
                                      : [const Color(0xFFF87171), const Color(0xFFEF4444)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: isNotSick
                                        ? const Color(0xFF34D399).withValues(alpha: 0.3)
                                        : const Color(0xFFF87171).withValues(alpha: 0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isNotSick ? Icons.check_circle_rounded : Icons.warning_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isNotSick ? 'Not sick' : 'Sick',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildInfoRow(
                          icon: Icons.calendar_today_rounded,
                          label: 'Date',
                          value: prediction.formattedDate,
                        ),
                        const SizedBox(height: 16),
                        _buildInfoRow(
                          icon: prediction.inputType == 'Image'
                              ? Icons.image_rounded
                              : prediction.inputType == 'CSV'
                              ? Icons.table_chart_rounded
                              : Icons.edit_rounded,
                          label: 'Analysis type',
                          value: prediction.inputType,
                        ),
                        if (!prediction.isTest) ...[
                          const SizedBox(height: 20),
                          const Divider(color: Color(0xFFE5E7EB), thickness: 1),
                          const SizedBox(height: 20),
                          _buildInfoRow(
                            icon: Icons.fingerprint_rounded,
                            label: 'Operation ID',
                            value: prediction.operationId,
                          ),
                          const SizedBox(height: 16),
                          _buildInfoRow(
                            icon: Icons.event_rounded,
                            label: 'Visit ID',
                            value: prediction.visitId,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Eye Analysis Report Section
              Text(
                'Eye analysis report',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF105DFB),
                ),
              ),
              const SizedBox(height: 12),
              _buildEyeCard('Left eye', 'leftEye'),
              const SizedBox(height: 16),
              _buildEyeCard('Right eye', 'rightEye'),
              const SizedBox(height: 24),

              // Overall Assessment
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.assessment,
                            color: isNotSick ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Overall assessment',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isNotSick
                                ? [const Color(0xFFD1FAE5), const Color(0xFFECFDF5)]
                                : [const Color(0xFFFEE2E2), const Color(0xFFFEF2F2)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isNotSick ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                            width: 2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isNotSick ? Icons.check_circle : Icons.warning,
                              color: isNotSick ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                              size: 32,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isNotSick ? 'No retinopathy detected' : 'Retinopathy detected',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: isNotSick
                                          ? const Color(0xFF065F46)
                                          : const Color(0xFF991B1B),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    isNotSick
                                        ? 'No sign of diabetic retinopathy was found in the analysed images.'
                                        : 'Signs of diabetic retinopathy were found. Please refer the patient to an ophthalmologist.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: isNotSick
                                          ? const Color(0xFF065F46)
                                          : const Color(0xFF991B1B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    Color iconColor = const Color(0xFF6B7280),
  }) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Color(0xFF475569),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF1E293B),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEyeCard(String title, String key) {
    final int? stage = prediction.data['${key}Stage'];
    final confidence = prediction.data['${key}Confidence'] as num? ?? 0;
    final color = stage == null
        ? const Color(0xFF64748B)
        : stage > 0
        ? const Color(0xFFEF4444)
        : const Color(0xFF10B981);
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          spacing: 16,
          children: [
            Row(
              spacing: 12,
              children: [
                Icon(Icons.visibility, color: color, size: 24),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildEyeValue('Stage', stage == null ? 'Not analysed' : 'Stage $stage', color),
                if (stage != null)
                  _buildEyeValue('Confidence', '${(confidence * 100).toStringAsFixed(1)}%', color),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEyeValue(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
        Text(
          value,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: color),
        ),
      ],
    );
  }
}
