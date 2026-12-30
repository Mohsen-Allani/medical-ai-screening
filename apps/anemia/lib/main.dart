import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import 'auth/auth_screen.dart';
import 'auth/waiting_for_approval.dart';
import 'csv/upload_csv.dart';
import 'doctor/change_email.dart';
import 'doctor/change_password.dart';
import 'doctor/doctor_account.dart';
import 'input_form/manual_input.dart';
import 'models/prediction.dart';
import 'patient/edit_patient_screen.dart';
import 'patient/history_screen.dart';
import 'patient/home_patient.dart';
import 'patient/new_patient_screen.dart';
import 'patient/prediction_details.dart';
import 'patient/search_patient_screen.dart';
import 'services/api.dart';
import 'test_mode/test_mode_screen.dart';
import 'trash/trash_screen.dart';
import 'widgets/nav_wrapper.dart';

void main() {
  Api.onSessionExpired = () => _router.go('/login');
  runApp(const AnemiaApp());
}

GoRoute _page(String path, Widget Function(GoRouterState state) build) {
  return GoRoute(path: path, builder: (context, state) => build(state));
}

String? _param(GoRouterState state, String name) => state.uri.queryParameters[name];

final _router = GoRouter(
  routes: [
    _page('/', (state) => const AuthScreen()),
    _page('/login', (state) => const AuthScreen()),
    _page('/waiting-for-approval', (state) => const WaitingApprovalScreen()),
    _page(
      '/file-csv',
      (state) =>
          CsvPickerScreen(patientId: _param(state, 'patientId'), visitId: _param(state, 'visitId')),
    ),
    _page(
      '/manual-entry',
      (state) => ManualInputScreen(
        patientId: _param(state, 'patientId'),
        visitId: _param(state, 'visitId'),
      ),
    ),
    GoRoute(
      path: '/prediction',
      // The prediction is lost when the page is reloaded in a browser.
      redirect: (context, state) => state.extra is Prediction ? null : '/',
      builder: (context, state) => PredictionDetailsPage(prediction: state.extra as Prediction),
    ),
    // These screens keep the navigation bar at the bottom.
    ShellRoute(
      builder: (context, state, child) => NavWrapper(location: state.uri.path, child: child),
      routes: [
        _page('/home-patient', (state) => const HomePatient()),
        _page('/new-patient', (state) => const NewPatientScreen()),
        _page('/search-patient', (state) => const SearchPatientScreen()),
        _page(
          '/edit-patient',
          (state) => EditPatientScreen(patientId: _param(state, 'patientId') ?? ''),
        ),
        _page('/history', (state) => const HistoryScreen()),
        _page('/trash', (state) => const TrashScreen()),
        _page('/doctor-account', (state) => const DoctorAccountScreen()),
        _page('/change-password', (state) => const ChangePasswordScreen()),
        _page('/change-email', (state) => const ChangeEmailScreen()),
        _page('/test-mode', (state) => const TestModeScreen()),
      ],
    ),
  ],
);

class AnemiaApp extends StatelessWidget {
  const AnemiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Anemia Screening',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      routerConfig: _router,
      // Status bar of the screens without an app bar.
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        child: child!,
      ),
    );
  }
}
