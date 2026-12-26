import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/patient.dart';
import '../report/report.dart';
import '../services/api.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/messages.dart';

class SearchPatientScreen extends StatefulWidget {
  const SearchPatientScreen({super.key});

  @override
  State<SearchPatientScreen> createState() => _SearchPatientScreenState();
}

class _SearchPatientScreenState extends State<SearchPatientScreen> {
  final _searchController = TextEditingController();
  List<Patient> _patients = [];
  List<Patient> _filteredPatients = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterPatients);
    _loadPatients();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPatients() async {
    try {
      _patients = await Patient.loadAll();
      if (mounted) _filterPatients();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterPatients() {
    final text = _searchController.text.toLowerCase();
    setState(() {
      _filteredPatients = _patients.where((patient) {
        return patient.name.toLowerCase().contains(text) ||
            patient.id.toLowerCase().contains(text) ||
            '${patient.age}'.contains(text) ||
            (patient.nationalId ?? '').contains(text);
      }).toList();
    });
  }

  Future<void> _moveToTrash(Patient patient) async {
    try {
      await Api.post('/move_to_trash', {'patient_id': patient.id});
      if (!mounted) return;
      _patients.remove(patient);
      _filterPatients();
      showMessage(context, 'Patient moved to the trash');
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    }
  }

  void _showDeleteConfirmationDialog(Patient patient) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.warning_rounded, color: Colors.red, size: 24),
            const SizedBox(width: 8),
            Text(
              'Confirm deletion',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.red[700]),
            ),
          ],
        ),
        content: Text(
          'Move ${patient.name} to the trash? You can restore this patient later.',
          style: const TextStyle(fontSize: 16, color: Colors.black87),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(fontSize: 16, color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _moveToTrash(patient);
            },
            child: Text(
              'Move',
              style: TextStyle(fontSize: 16, color: Colors.red[700], fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editPatient(Patient patient) async {
    await context.push('/edit-patient?patientId=${patient.id}');
    if (mounted) _loadPatients();
  }

  Future<void> _generatePatientReport(Patient patient) async {
    try {
      await sharePatientReport(patient.id);
    } catch (error) {
      if (mounted) showMessage(context, 'Could not create the PDF: $error');
    }
  }

  Future<String?> _createVisit(Patient patient) async {
    try {
      final data = await Api.post('/add_visit', {'patient_id': patient.id});
      return data['visitId'];
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
      return null;
    }
  }

  /// Opens a prediction screen for one visit, then refreshes the list.
  Future<void> _openOperation(String route, Patient patient, String visitId) async {
    await context.push('$route?patientId=${patient.id}&visitId=$visitId');
    if (mounted) _loadPatients();
  }

  void _showVisitSelectionDialog(Patient patient, String route) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Choose a visit for ${patient.name}'),
        content: patient.visits.isEmpty
            ? const Text('No visit found for this patient.')
            : SizedBox(
                width: double.maxFinite,
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final visit in patient.visits)
                      _buildVisitCard(visit, () {
                        Navigator.pop(dialogContext);
                        _openOperation(route, patient, visit['id']);
                      }),
                  ],
                ),
              ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              final visitId = await _createVisit(patient);
              if (visitId != null && mounted) _openOperation(route, patient, visitId);
            },
            child: const Text('Create a new visit'),
          ),
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        ],
      ),
    );
  }

  Widget _buildVisitCard(Map<String, dynamic> visit, VoidCallback onTap) {
    final date = DateTime.tryParse(visit['createdAt'] ?? '')?.toLocal();
    final operationCount = (visit['operations'] as List).length;
    return Card(
      color: Colors.blueGrey[50],
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: const Icon(Icons.medical_services_rounded, color: Colors.teal),
        title: Text(
          date == null ? 'Unknown date' : 'Visit of ${date.day}/${date.month}/${date.year}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          operationCount > 0 ? 'Saved operations: $operationCount' : 'No operation saved',
        ),
        onTap: onTap,
      ),
    );
  }

  void _startOperation(Patient patient) {
    void choose(BuildContext dialogContext, String route) {
      Navigator.pop(dialogContext);
      _showVisitSelectionDialog(patient, route);
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Operation type'),
        content: const Text('Choose how to enter the blood values:'),
        actions: [
          TextButton(
            onPressed: () => choose(dialogContext, '/file-csv'),
            child: const Text('Import a CSV file'),
          ),
          TextButton(
            onPressed: () => choose(dialogContext, '/manual-entry'),
            child: const Text('Manual entry'),
          ),
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: AppBar(
          backgroundColor: Theme.of(context).cardColor,
          automaticallyImplyLeading: false,
          title: Text(
            'Search patients',
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
          ),
          leading: CustomBackButton(fallbackRoute: '/home-patient'),
          actions: [
            IconButton(
              icon: const Icon(Icons.delete_rounded, color: Colors.red),
              onPressed: () => context.go('/trash'),
              tooltip: 'Trash',
            ),
          ],
          centerTitle: true,
          elevation: 0,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: const [
                        BoxShadow(
                          blurRadius: 10,
                          spreadRadius: 2,
                          color: Color(0x20000000),
                          offset: Offset(0, 4),
                        ),
                      ],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextFormField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Enter the patient\'s name, ID or age',
                        hintStyle: Theme.of(
                          context,
                        ).textTheme.labelMedium?.copyWith(color: Colors.grey.shade600),
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: Colors.grey.shade600,
                          size: 24,
                        ),
                      ),
                      style: Theme.of(context).textTheme.bodyMedium,
                      cursorColor: Theme.of(context).primaryColor,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _filteredPatients.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Container(
                            width: double.infinity,
                            height: 200,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              boxShadow: const [
                                BoxShadow(
                                  blurRadius: 10,
                                  spreadRadius: 2,
                                  color: Color(0x20000000),
                                  offset: Offset(0, 4),
                                ),
                              ],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.max,
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.search_off_outlined,
                                    color: Colors.grey.shade600,
                                    size: 48,
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'No results found',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium?.copyWith(color: Colors.grey.shade600),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Try another search or add a new patient',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.labelMedium,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: EdgeInsets.zero,
                          shrinkWrap: true,
                          scrollDirection: Axis.vertical,
                          itemCount: _filteredPatients.length,
                          itemBuilder: (context, index) {
                            final patient = _filteredPatients[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: Container(
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  boxShadow: const [
                                    BoxShadow(
                                      blurRadius: 10,
                                      spreadRadius: 2,
                                      color: Color(0x20000000),
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12.0),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.max,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      // Patient icon
                                      Image.asset(
                                        'assets/patient.png',
                                        width: 40,
                                        height: 50,
                                        fit: BoxFit.cover,
                                      ),
                                      const SizedBox(width: 12),
                                      // Patient info
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              patient.name,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.black,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Phone: ${patient.phoneNumber}',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Age: ${patient.age}',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                            if (patient.nationalId != null &&
                                                patient.nationalId!.isNotEmpty)
                                              Text(
                                                'National ID: ${patient.nationalId}',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      // Action buttons
                                      Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          // Top row: Edit and New Operation buttons
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // Edit button
                                              IconButton(
                                                onPressed: () => _editPatient(patient),
                                                icon: const Icon(
                                                  Icons.edit_rounded,
                                                  color: Colors.blue,
                                                  size: 20,
                                                ),
                                                style: IconButton.styleFrom(
                                                  backgroundColor: Colors.blue[50],
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  fixedSize: const Size(40, 40),
                                                ),
                                                tooltip: 'Edit patient details',
                                              ),
                                              const SizedBox(width: 8),
                                              // New Operation button
                                              IconButton(
                                                onPressed: () => _startOperation(patient),
                                                icon: const Icon(
                                                  Icons.add_circle_outline,
                                                  color: Colors.deepPurple,
                                                  size: 20,
                                                ),
                                                style: IconButton.styleFrom(
                                                  backgroundColor: Colors.deepPurple[50],
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  fixedSize: const Size(40, 40),
                                                ),
                                                tooltip: 'New operation',
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          // Bottom row: Report and Delete buttons
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // Generate PDF/report button
                                              IconButton(
                                                onPressed: () => _generatePatientReport(patient),
                                                icon: const Icon(
                                                  Icons.picture_as_pdf,
                                                  color: Colors.green,
                                                  size: 20,
                                                ),
                                                style: IconButton.styleFrom(
                                                  backgroundColor: Colors.green[50],
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  fixedSize: const Size(40, 40),
                                                ),
                                                tooltip: 'Create a PDF report',
                                              ),
                                              const SizedBox(width: 8),
                                              // Delete button
                                              IconButton(
                                                onPressed: () =>
                                                    _showDeleteConfirmationDialog(patient),
                                                icon: Icon(
                                                  Icons.delete_rounded,
                                                  color: Colors.red[700],
                                                  size: 20,
                                                ),
                                                style: IconButton.styleFrom(
                                                  backgroundColor: Colors.red[50],
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  fixedSize: const Size(40, 40),
                                                ),
                                                tooltip: 'Delete',
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
                const SizedBox(height: 16),
                FloatingActionButton.extended(
                  onPressed: () {
                    context.push('/new-patient');
                  },
                  backgroundColor: Theme.of(context).primaryColor,
                  elevation: 2,
                  label: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      const Icon(Icons.person_add_alt_1, color: Colors.white, size: 24),
                      const SizedBox(width: 8),
                      Text(
                        'Add a new patient',
                        style: Theme.of(
                          context,
                        ).textTheme.titleSmall?.copyWith(color: Colors.white),
                      ),
                    ],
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
