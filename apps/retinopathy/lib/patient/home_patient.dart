import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/doctor.dart';

/// Main menu. A pending doctor only sees the demo.
class HomePatient extends StatefulWidget {
  const HomePatient({super.key});

  @override
  State<HomePatient> createState() => _HomePatientState();
}

class _HomePatientState extends State<HomePatient> {
  final Future<Doctor> _doctor = Doctor.load();

  @override
  void initState() {
    super.initState();
    _leaveWithoutTrials();
  }

  Future<void> _leaveWithoutTrials() async {
    try {
      final doctor = await _doctor;
      if (mounted && !doctor.isApproved && doctor.trialsLeft == 0) {
        context.go('/waiting-for-approval');
      }
    } catch (_) {
      // The builder below shows the error.
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Doctor>(
      future: _doctor,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        final doctor = snapshot.data;
        if (doctor == null) return const Center(child: CircularProgressIndicator());
        return _buildMenu(context, doctor);
      },
    );
  }

  Widget _buildMenu(BuildContext context, Doctor doctor) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
          child: Column(
            spacing: 24,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  boxShadow: const [
                    BoxShadow(blurRadius: 10, color: Color(0x26000000), offset: Offset(0, 4)),
                  ],
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.medical_services_rounded, color: Colors.white, size: 60),
              ),
              Text(
                'Welcome to the retinopathy diagnosis app',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              Text(
                'Choose what you want to do:',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(fontSize: 16),
              ),
              if (doctor.isApproved) ...[
                _buildCard(
                  context,
                  icon: Icons.person_add_rounded,
                  color: const Color(0xFF4B39EF),
                  title: 'New patient',
                  subtitle: 'Register a new patient',
                  route: '/new-patient',
                ),
                _buildCard(
                  context,
                  icon: Icons.person_search_rounded,
                  color: const Color(0xFF39D2C0),
                  title: 'Existing patient',
                  subtitle: 'Search the patient records',
                  route: '/search-patient',
                ),
              ],
              _buildCard(
                context,
                icon: Icons.play_circle_outline_rounded,
                color: const Color(0xFF6D4C41),
                title: 'Demo',
                subtitle: 'Try an analysis without saving it',
                route: '/image-prediction',
              ),
              if (!doctor.isApproved)
                Text.rich(
                  TextSpan(
                    text: 'Your account is not approved yet. Only the demo mode is available.\n\n',
                    style: TextStyle(color: Colors.red[700], fontWeight: FontWeight.bold),
                    children: [
                      TextSpan(
                        text: 'Trials used: ${doctor.trialCount}/${Doctor.freeTrials}',
                        style: TextStyle(color: Colors.orange[700], fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String route,
  }) {
    return InkWell(
      onTap: () => context.go(route),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: const [
            BoxShadow(blurRadius: 8, color: Color(0x1A000000), offset: Offset(0, 2)),
          ],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: color, size: 24),
          ],
        ),
      ),
    );
  }
}
