import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/doctor.dart';
import '../services/api.dart';
import '../widgets/messages.dart';

class WaitingApprovalScreen extends StatefulWidget {
  const WaitingApprovalScreen({super.key});

  @override
  State<WaitingApprovalScreen> createState() => _WaitingApprovalScreenState();
}

class _WaitingApprovalScreenState extends State<WaitingApprovalScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _checkStatus());
    _checkStatus();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _checkStatus({bool byHand = false}) async {
    try {
      final doctor = await Doctor.load();
      if (!mounted) return;
      if (doctor.isApproved) {
        showMessage(context, 'Your doctor account has been approved. You can start now.');
        context.go('/home-patient');
      } else if (doctor.isRejected) {
        await _signOut();
      } else if (byHand) {
        showMessage(context, 'Your account is still waiting for approval.');
      }
    } on ApiException catch (error) {
      if (mounted && byHand) showMessage(context, error.message);
    }
  }

  Future<void> _signOut() async {
    await Api.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Card(
              elevation: 15,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(1.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Header with the icon and the title
                    Container(
                      padding: const EdgeInsets.all(44.0),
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
                      child: Column(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 60, color: Colors.white),
                          const SizedBox(height: 10),
                          Text(
                            'Thank you for signing up!',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.lato(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Content
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 10),
                          // Information
                          Text(
                            'An administrator is checking your account. You will be notified here as soon as it is approved.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.lato(fontSize: 16, color: Colors.grey[700]),
                          ),
                          const SizedBox(height: 20),
                          // Refresh button
                          ElevatedButton(
                            onPressed: () => _checkStatus(byHand: true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue[700],
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.refresh, color: Colors.white),
                                const SizedBox(width: 8),
                                Text(
                                  'Refresh status',
                                  style: GoogleFonts.lato(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Sign out button
                          OutlinedButton(
                            onPressed: _signOut,
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.grey),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.logout, color: Colors.grey),
                                const SizedBox(width: 8),
                                Text(
                                  'Sign out',
                                  style: GoogleFonts.lato(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[700],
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
          ),
        ),
      ),
    );
  }
}
