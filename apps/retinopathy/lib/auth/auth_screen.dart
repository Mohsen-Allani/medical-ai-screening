import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/doctor.dart';
import '../services/api.dart';
import '../widgets/messages.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String _errorMessage = '';
  bool _isLogin = true;
  bool _isLoading = false;
  bool _obscureText = true;
  bool _checkingToken = true;

  @override
  void initState() {
    super.initState();
    _resumeSession();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Skips this screen when the doctor is still signed in.
  Future<void> _resumeSession() async {
    if (await Api.token() != null) {
      try {
        final doctor = await Doctor.load();
        if (!mounted) return;
        if (!doctor.isRejected) return context.go('/home-patient');
        await Api.signOut();
      } on ApiException {
        // The doctor can still sign in below.
      }
    }
    if (mounted) setState(() => _checkingToken = false);
  }

  /// Returns the problems of a new account, one per line.
  String _signUpProblems(String email, String password) {
    return [
      if (!RegExp(r'^[\w.+-]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(email))
        'Invalid email format (example: user@domain.com)',
      if (password.length < 8) 'The password must have at least 8 characters',
      if (!RegExp(r'[A-Za-z]').hasMatch(password)) 'The password must contain at least one letter',
      if (!RegExp(r'\d').hasMatch(password)) 'The password must contain at least one number',
    ].join('\n');
  }

  Future<void> _authenticate() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    if (email.isEmpty || password.isEmpty) {
      return _showError('Please fill in all the fields.');
    }
    if (!_isLogin) {
      final problems = _signUpProblems(email, password);
      if (problems.isNotEmpty) return _showError(problems);
    }

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      final credentials = {'email': email, 'password': password};
      if (_isLogin) {
        await _signIn(credentials);
      } else {
        final data = await Api.post('/signup', credentials);
        if (!mounted) return;
        showMessage(context, data['message']);
        setState(() => _isLogin = true);
      }
    } on ApiException catch (error) {
      if (mounted) _showError(error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signIn(Map<String, dynamic> credentials) async {
    await Api.signOut();
    final data = await Api.post('/login', credentials);
    if (Doctor.fromJson(data).isRejected) {
      if (mounted) _showAccessDenied();
      return;
    }
    await Api.saveToken(data['access_token']);
    if (mounted) context.go('/home-patient');
  }

  void _showAccessDenied() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Access denied'),
        content: const Text('Your access was refused. Please contact an administrator.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK')),
        ],
      ),
    );
  }

  void _showError(String message) {
    setState(() => _errorMessage = message);
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingToken) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final isSignUp = !_isLogin;
    final signUpAccent = Colors.teal[200];
    final signUpIcon = Colors.teal[400];
    final signUpText = Colors.teal[800];
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          _isLogin ? 'Sign in' : 'Sign up',
          style: GoogleFonts.lato(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        backgroundColor: signUpAccent,
      ),

      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.only(
                left: 16.0,
                right: 16.0,
                top: 16.0,
                bottom: MediaQuery.of(context).viewInsets.bottom + 16.0,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isSignUp)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 24),
                        Icon(Icons.verified_user_rounded, size: 60, color: signUpIcon),
                        const SizedBox(height: 12),
                        Text(
                          'Create a new account',
                          style: GoogleFonts.lato(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: signUpText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Welcome! Fill in the fields below to sign up.',
                          style: GoogleFonts.lato(fontSize: 16, color: signUpText),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        TextField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            labelText: 'Email address',
                            prefixIcon: Icon(Icons.email_outlined, color: signUpAccent),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _passwordController,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: Icon(Icons.lock_outline, color: signUpAccent),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureText ? Icons.visibility : Icons.visibility_off,
                                color: signUpAccent,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureText = !_obscureText;
                                });
                              },
                            ),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          obscureText: _obscureText,
                        ),
                        const SizedBox(height: 16),
                        if (_errorMessage.isNotEmpty)
                          Text(_errorMessage, style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _authenticate,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: signUpAccent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                          ),
                          icon: const Icon(Icons.verified_user_rounded, color: Colors.white),
                          label: const Text('Sign up', style: TextStyle(color: Colors.white)),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isLogin = true;
                              _errorMessage = '';
                              _emailController.clear();
                              _passwordController.clear();
                            });
                          },
                          child: Text(
                            'Already have an account? Sign in',
                            style: TextStyle(color: signUpText),
                          ),
                        ),
                      ],
                    ),
                  if (!isSignUp)
                    Column(
                      children: [
                        Image.asset('assets/login-logo.png', height: 290, width: 290),
                        const SizedBox(height: 30),
                        TextField(
                          controller: _emailController,
                          decoration: InputDecoration(
                            labelText: 'Email address',
                            prefixIcon: const Icon(Icons.email_outlined, color: Colors.teal),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _passwordController,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline, color: Colors.teal),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscureText ? Icons.visibility : Icons.visibility_off,
                                color: Colors.teal,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureText = !_obscureText;
                                });
                              },
                            ),
                          ),
                          obscureText: _obscureText,
                        ),
                        const SizedBox(height: 16),
                        if (_errorMessage.isNotEmpty)
                          Text(_errorMessage, style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _authenticate,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal[200],
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                          ),
                          icon: const Icon(Icons.login, color: Colors.white),
                          label: const Text('Sign in', style: TextStyle(color: Colors.white)),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _isLogin = false;
                              _errorMessage = '';
                              _emailController.clear();
                              _passwordController.clear();
                            });
                          },
                          child: const Text(
                            'No account yet? Sign up',
                            style: TextStyle(color: Colors.teal),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
    );
  }
}
