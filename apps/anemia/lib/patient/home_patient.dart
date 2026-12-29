import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/doctor.dart';

/// Main menu of an approved doctor, or the trial card of a pending one.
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
        return doctor.isApproved
            ? _buildMenu(context)
            : _buildTrialCard(context, doctor.trialsLeft);
      },
    );
  }

  Widget _buildTrialCard(BuildContext context, int trialsLeft) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Card(
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: 0.15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFFFFF), Color(0xFFF8FAFC)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1976D2), Color(0xFF42A5F5)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1976D2).withValues(alpha: 0.3),
                          blurRadius: 12,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.medical_services_rounded,
                      color: Colors.white,
                      size: 40,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Title
                  Text(
                    'Trial mode',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: const Color(0xFF1976D2),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Subtitle
                  Text(
                    'Try the application',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(fontSize: 16, color: const Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 20),

                  // Trial counter
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF1976D2).withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      '$trialsLeft ${trialsLeft == 1 ? 'trial' : 'trials'} left',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1976D2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Demo button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
                      label: const Text(
                        'Start',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1976D2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        elevation: 4,
                        shadowColor: const Color(0xFF1976D2).withValues(alpha: 0.3),
                      ),
                      onPressed: () => context.go('/test-mode'),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Status info
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: const Color(0xFFF59E0B), size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Account waiting for approval',
                            style: TextStyle(
                              color: const Color(0xFFF59E0B),
                              fontWeight: FontWeight.w500,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMenu(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Align(
            alignment: Alignment.center,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Restore welcome icon and text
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
                      child: const Align(
                        child: Icon(Icons.medical_services_rounded, color: Colors.white, size: 60),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Welcome to the anemia screening app',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Choose what you want to do:',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    // Main buttons
                    ..._addSeparators([
                      // Add Patient button
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: InkWell(
                          onTap: () {
                            context.push('/new-patient');
                          },
                          child: _buildCard(
                            context,
                            icon: Icons.person_add_rounded,
                            iconColor: const Color(0xFF4B39EF),
                            bgColor: const Color(0x1A4B39EF),
                            title: 'New patient',
                            subtitle: 'Register a new patient',
                          ),
                        ),
                      ),
                      // Existing Patient button
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: InkWell(
                          onTap: () {
                            context.push('/search-patient');
                          },
                          child: _buildCard(
                            context,
                            icon: Icons.person_search_rounded,
                            iconColor: const Color(0xFF39D2C0),
                            bgColor: const Color(0x1A39D2C0),
                            title: 'Existing patient',
                            subtitle: 'Search the patient records',
                          ),
                        ),
                      ),
                      // Demo button (below the two main buttons)
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: InkWell(
                          onTap: () => context.go('/test-mode'),
                          child: _buildCard(
                            context,
                            icon: Icons.play_circle_outline_rounded,
                            iconColor: const Color(0xFF6D4C41),
                            bgColor: const Color(0x1A6D4C41),
                            title: 'Demo',
                            subtitle: 'Try a prediction without saving it',
                          ),
                        ),
                      ),
                    ], const SizedBox(height: 24)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _addSeparators(List<Widget> children, Widget separator) {
    final List<Widget> result = [];
    for (int i = 0; i < children.length; i++) {
      result.add(children[i]);
      if (i < children.length - 1) {
        result.add(separator);
      }
    }
    return result;
  }

  Widget _buildCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required Color bgColor,
    required String title,
    required String subtitle,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: const [BoxShadow(blurRadius: 8, color: Color(0x1A000000), offset: Offset(0, 2))],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
              child: Align(child: Icon(icon, color: iconColor, size: 32)),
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
            Icon(Icons.arrow_forward_ios_rounded, color: iconColor, size: 24),
          ],
        ),
      ),
    );
  }
}
