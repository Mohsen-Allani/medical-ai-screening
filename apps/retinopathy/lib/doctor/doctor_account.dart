import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/doctor.dart';
import '../services/api.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/messages.dart';

class DoctorAccountScreen extends StatefulWidget {
  const DoctorAccountScreen({super.key});

  @override
  State<DoctorAccountScreen> createState() => _DoctorAccountScreenState();
}

class _DoctorAccountScreenState extends State<DoctorAccountScreen> {
  Doctor? _doctor;
  int _patientCount = 0;
  int _visitCount = 0;
  int _predictionCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final doctor = await Doctor.load();
      final stats = await Api.post('/get_doctor_stats');
      if (!mounted) return;
      setState(() {
        _doctor = doctor;
        _patientCount = stats['patients'];
        _visitCount = stats['visits'];
        _predictionCount = stats['predictions'];
      });
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signOut() async {
    await Api.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth > 600;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).primaryColor,
        elevation: 2,
        title: Text(
          'Doctor account',
          style: TextStyle(
            fontSize: isLargeScreen ? 28 : 22,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        leading: CustomBackButton(fallbackRoute: '/home-patient', color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(isLargeScreen ? 24.0 : 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: isLargeScreen ? 70 : 50,
                            backgroundImage: const AssetImage('assets/doctor_avatar.jpeg'),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _doctor?.fullName ?? '',
                            style: TextStyle(
                              fontSize: isLargeScreen ? 20 : 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _doctor?.email ?? 'Email not available',
                            style: TextStyle(fontSize: isLargeScreen ? 18 : 14),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isLargeScreen ? 32 : 24),

                    Text(
                      'Statistics',
                      style: TextStyle(
                        fontSize: isLargeScreen ? 24 : 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: isLargeScreen ? 10 : 10),
                    Wrap(
                      spacing: isLargeScreen ? 20 : 5,
                      runSpacing: isLargeScreen ? 20 : 12,
                      alignment: WrapAlignment.center,
                      children: [
                        _buildStatCard(
                          context: context,
                          icon: Icons.person,
                          title: 'Patients',
                          value: _patientCount.toString(),
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).primaryColor.withValues(alpha: 0.6),
                              Theme.of(context).primaryColor.withValues(alpha: 0.9),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        _buildStatCard(
                          context: context,
                          icon: Icons.event,
                          title: 'Visits',
                          value: _visitCount.toString(),
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).primaryColor.withValues(alpha: 0.7),
                              Theme.of(context).primaryColor,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        _buildStatCard(
                          context: context,
                          icon: Icons.image,
                          title: 'Predictions',
                          value: _predictionCount.toString(),
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).primaryColor.withValues(alpha: 0.8),
                              Theme.of(context).primaryColor.withValues(alpha: 1.0),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: isLargeScreen ? 32 : 24),

                    Text(
                      'Settings',
                      style: TextStyle(
                        fontSize: isLargeScreen ? 24 : 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: isLargeScreen ? 16 : 12),
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        children: [
                          ListTile(
                            leading: Icon(
                              Icons.lock,
                              color: Theme.of(context).primaryColor,
                              size: isLargeScreen ? 28 : 24,
                            ),
                            title: Text(
                              'Change password',
                              style: TextStyle(fontSize: isLargeScreen ? 18 : 16),
                            ),
                            trailing: Icon(Icons.arrow_forward_ios, size: isLargeScreen ? 20 : 16),
                            onTap: () {
                              context.go('/change-password');
                            },
                          ),
                          ListTile(
                            leading: Icon(
                              Icons.email,
                              color: Theme.of(context).primaryColor,
                              size: isLargeScreen ? 28 : 24,
                            ),
                            title: Text(
                              'Change email',
                              style: TextStyle(fontSize: isLargeScreen ? 18 : 16),
                            ),
                            trailing: Icon(Icons.arrow_forward_ios, size: isLargeScreen ? 20 : 16),
                            onTap: () {
                              context.go('/change-email');
                            },
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: isLargeScreen ? 32 : 24),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => _signOut(),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.red, width: 2),
                          padding: EdgeInsets.symmetric(vertical: isLargeScreen ? 20 : 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(
                          'Sign out',
                          style: TextStyle(
                            fontSize: isLargeScreen ? 18 : 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String value,
    required LinearGradient gradient,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isLargeScreen = screenWidth > 600;
    final cardWidth = screenWidth < 400 ? screenWidth * 0.25 : (isLargeScreen ? 120.0 : 90.0);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: cardWidth,
          height: isLargeScreen ? 130 : 110,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Theme.of(context).primaryColor.withValues(alpha: 0.2),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: isLargeScreen ? 36 : 28, color: Colors.white),
              const SizedBox(height: 6),
              Text(
                value,
                style: TextStyle(
                  fontSize: isLargeScreen ? 24 : 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: isLargeScreen ? 14 : 12,
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
