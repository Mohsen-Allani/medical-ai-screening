import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/patient.dart';
import '../services/api.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/messages.dart';

class EditPatientScreen extends StatefulWidget {
  const EditPatientScreen({super.key, required this.patientId});

  final String patientId;

  @override
  State<EditPatientScreen> createState() => _EditPatientScreenState();
}

class _EditPatientScreenState extends State<EditPatientScreen> {
  static const _genderOptions = ['Male', 'Female', 'Other'];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _birthDateController = TextEditingController();
  final _phoneController = TextEditingController();
  final _nationalIdController = TextEditingController();
  String? _selectedGender;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadPatient();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _birthDateController.dispose();
    _phoneController.dispose();
    _nationalIdController.dispose();
    super.dispose();
  }

  Future<void> _loadPatient() async {
    try {
      final patient = await Patient.load(widget.patientId);
      if (!mounted) return;
      setState(() {
        _nameController.text = patient.name;
        _birthDateController.text = patient.birthDate ?? '';
        _phoneController.text = patient.phoneNumber ?? '';
        _nationalIdController.text = patient.nationalId ?? '';
        _selectedGender = _genderOptions.contains(patient.gender) ? patient.gender : null;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      showMessage(context, error.message);
      _close();
    }
  }

  /// Returns to the patient list, which reloads when this screen is popped.
  void _close() => context.canPop() ? context.pop() : context.go('/search-patient');

  Future<void> _selectDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_birthDateController.text) ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) _birthDateController.text = DateFormat('yyyy-MM-dd').format(picked);
  }

  Future<void> _updatePatient() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await Api.post('/edit_patient', {
        'patient_id': widget.patientId,
        'updates': {
          'name': _nameController.text.trim(),
          'birthDate': _birthDateController.text,
          'age': Patient.ageFrom(_birthDateController.text),
          'phoneNumber': _phoneController.text.trim(),
          'gender': _selectedGender,
          'nationalId': _nationalIdController.text.trim(),
        },
      });
      if (!mounted) return;
      showMessage(context, 'Patient details updated');
      _close();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: Colors.grey[100], // Light grey background
        appBar: AppBar(
          backgroundColor: Theme.of(context).cardColor,
          automaticallyImplyLeading: false,
          title: Text(
            'Edit patient',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          leading: CustomBackButton(fallbackRoute: '/search-patient'),
          centerTitle: true,
          elevation: 0,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 10,
                              spreadRadius: 2,
                              color: Color(0x20000000),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          style: Theme.of(context).textTheme.bodyMedium,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'The full name is required';
                            } else if (!RegExp(r"^[A-Za-zÀ-ÿ\s'-]+$").hasMatch(value)) {
                              return 'The name can only contain letters and spaces';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 10,
                              spreadRadius: 2,
                              color: Color(0x20000000),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: _birthDateController,
                          readOnly: true,
                          onTap: () => _selectDate(context),
                          decoration: const InputDecoration(
                            labelText: 'Date of birth',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            suffixIcon: Icon(Icons.calendar_today),
                          ),
                          style: Theme.of(context).textTheme.bodyMedium,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'The date of birth is required';
                            }
                            try {
                              final date = DateTime.parse(value);
                              if (date.isAfter(DateTime.now())) {
                                return 'The date must be in the past';
                              }
                            } catch (e) {
                              return 'Invalid date format (YYYY-MM-DD)';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 10,
                              spreadRadius: 2,
                              color: Color(0x20000000),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: _phoneController,
                          decoration: const InputDecoration(
                            labelText: 'Phone number',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          keyboardType: TextInputType.phone,
                          style: Theme.of(context).textTheme.bodyMedium,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'The phone number is required';
                            }
                            if (!RegExp(r'^\d{8}$').hasMatch(value)) {
                              return 'The phone number must have exactly 8 digits';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 10,
                              spreadRadius: 2,
                              color: Color(0x20000000),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: DropdownButtonFormField<String>(
                          value: _selectedGender,
                          decoration: const InputDecoration(
                            labelText: 'Gender',
                            border: InputBorder.none,
                          ),
                          items: _genderOptions.map((String gender) {
                            return DropdownMenuItem<String>(value: gender, child: Text(gender));
                          }).toList(),
                          onChanged: (String? newValue) {
                            setState(() {
                              _selectedGender = newValue;
                            });
                          },
                          style: Theme.of(context).textTheme.bodyMedium,
                          dropdownColor: Colors.white,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'The gender is required';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                              blurRadius: 10,
                              spreadRadius: 2,
                              color: Color(0x20000000),
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextFormField(
                          controller: _nationalIdController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'National ID (optional)',
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          ),
                          style: Theme.of(context).textTheme.bodyMedium,
                          validator: (value) {
                            if (value != null && value.isNotEmpty) {
                              if (!RegExp(r'^\d{8}$').hasMatch(value)) {
                                return 'The national ID must have exactly 8 digits';
                              }
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        onPressed: _isSaving ? null : _updatePatient,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Save',
                                style: TextStyle(fontSize: 16, color: Colors.white),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
