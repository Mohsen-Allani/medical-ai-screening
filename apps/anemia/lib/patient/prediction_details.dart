import 'package:flutter/material.dart';

import '../models/prediction.dart';
import '../widgets/custom_back_button.dart';

class PredictionDetailsPage extends StatelessWidget {
  const PredictionDetailsPage({super.key, required this.prediction});

  final Prediction prediction;

  @override
  Widget build(BuildContext context) {
    final isNotMegaloblastic = !prediction.isMegaloblastic;

    final inputs = prediction.data['inputs'] as Map<String, dynamic>? ?? {};
    final optionalFields = prediction.data['optionalFields'] as Map<String, dynamic>? ?? {};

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
                                  colors: isNotMegaloblastic
                                      ? [const Color(0xFF34D399), const Color(0xFF10B981)]
                                      : [const Color(0xFFF87171), const Color(0xFFEF4444)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: isNotMegaloblastic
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
                                    isNotMegaloblastic
                                        ? Icons.check_circle_rounded
                                        : Icons.warning_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    isNotMegaloblastic ? 'Not megaloblastic' : 'Megaloblastic',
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
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withValues(alpha: 0.1),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Confidence score',
                                style: TextStyle(
                                  color: Color(0xFF475569),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                prediction.formattedProbability,
                                style: TextStyle(
                                  color: isNotMegaloblastic
                                      ? const Color(0xFF10B981)
                                      : const Color(0xFFEF4444),
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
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
                          label: 'Input type',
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
              // Input Data Section
              Text(
                'Input data',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF105DFB),
                ),
              ),
              const SizedBox(height: 12),
              if (inputs.isNotEmpty)
                _buildValuesCard(inputs)
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: Text(
                    'No input data available.',
                    style: TextStyle(color: Colors.grey[600], fontStyle: FontStyle.italic),
                  ),
                ),
              if (optionalFields.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Optional fields',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF105DFB),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildValuesCard(optionalFields),
                    ],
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

  Widget _buildValuesCard(Map<String, dynamic> values) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (final entry in values.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        entry.key,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF475569),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        '${entry.value}',
                        style: const TextStyle(color: Color(0xFF1E293B)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
