import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/prediction.dart';
import '../services/api.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/messages.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  String? _selectedPredictionResult;
  DateTimeRange? _selectedDateRange;
  List<Prediction> _predictions = [];
  List<Prediction> _filteredPredictions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_filterPredictions);
    _loadPredictions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPredictions() async {
    try {
      _predictions = await Prediction.loadAll();
      if (mounted) _filterPredictions();
    } on ApiException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool _matchesFilters(Prediction prediction) {
    final text = _searchController.text.toLowerCase();
    final inText =
        prediction.patientName.toLowerCase().contains(text) ||
        prediction.patientId.toLowerCase().contains(text);

    final result = _selectedPredictionResult;
    final inResult =
        result == null ||
        result == 'All' ||
        (result == 'Megaloblastic') == prediction.isMegaloblastic;

    final range = _selectedDateRange;
    final inRange =
        range == null ||
        (!prediction.createdAt.isBefore(range.start) &&
            prediction.createdAt.isBefore(range.end.add(const Duration(days: 1))));

    return inText && inResult && inRange;
  }

  void _filterPredictions() {
    setState(() => _filteredPredictions = _predictions.where(_matchesFilters).toList());
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: _selectedDateRange,
    );
    if (picked == null) return;
    _selectedDateRange = picked;
    _filterPredictions();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF6F6F6),
        appBar: AppBar(
          backgroundColor: Theme.of(context).cardColor,
          elevation: 2,
          leading: CustomBackButton(fallbackRoute: '/home-patient'),
          title: const Text(
            'Prediction History',
            style: TextStyle(color: Color(0xFF12151C), fontSize: 24, fontWeight: FontWeight.w600),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'Search by patient name or ID',
                            hintStyle: const TextStyle(
                              color: Color(0xFF5A5C60),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: const BorderSide(color: Color(0xFFE0E3E7), width: 1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(color: Color(0xFF105DFB), width: 1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF6F6F6),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12.0,
                              horizontal: 16.0,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: Color(0xFF5A5C60),
                              size: 20,
                            ),
                          ),
                          style: const TextStyle(color: Color(0xFF12151C), fontSize: 14),
                        ),
                        const SizedBox(height: 16),
                        isSmallScreen
                            ? Column(
                                children: [
                                  GestureDetector(
                                    onTap: () => _selectDateRange(context),
                                    child: Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF6F6F6),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: const Color(0xFFE0E3E7),
                                          width: 1,
                                        ),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0,
                                          vertical: 8.0,
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              _selectedDateRange == null
                                                  ? 'Date Range'
                                                  : '${DateFormat('MMM d').format(_selectedDateRange!.start)} - ${DateFormat('MMM d').format(_selectedDateRange!.end)}',
                                              style: const TextStyle(
                                                color: Color(0xFF12151C),
                                                fontSize: 14,
                                              ),
                                            ),
                                            const Icon(
                                              Icons.calendar_today_rounded,
                                              color: Color(0xFF5A5C60),
                                              size: 20,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6F6F6),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFFE0E3E7), width: 1),
                                    ),
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<String>(
                                        value: _selectedPredictionResult,
                                        hint: const Text(
                                          'Prediction Result',
                                          style: TextStyle(color: Color(0xFF12151C), fontSize: 14),
                                        ),
                                        items: const [
                                          DropdownMenuItem(
                                            value: 'All',
                                            child: Text(
                                              'All',
                                              style: TextStyle(
                                                color: Color(0xFF12151C),
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          DropdownMenuItem(
                                            value: 'Not megaloblastic',
                                            child: Text(
                                              '✅ Not megaloblastic',
                                              style: TextStyle(
                                                color: Color(0xFF12151C),
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                          DropdownMenuItem(
                                            value: 'Megaloblastic',
                                            child: Text(
                                              '⚠️ Megaloblastic',
                                              style: TextStyle(
                                                color: Color(0xFF12151C),
                                                fontSize: 14,
                                              ),
                                            ),
                                          ),
                                        ],
                                        onChanged: (value) {
                                          setState(() {
                                            _selectedPredictionResult = value;
                                          });
                                          _filterPredictions();
                                        },
                                        isExpanded: true,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0,
                                          vertical: 8.0,
                                        ),
                                        icon: const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Color(0xFF5A5C60),
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => _selectDateRange(context),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF6F6F6),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: const Color(0xFFE0E3E7),
                                            width: 1,
                                          ),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8.0,
                                            vertical: 8.0,
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  _selectedDateRange == null
                                                      ? 'Date Range'
                                                      : '${DateFormat('MMM d').format(_selectedDateRange!.start)} - ${DateFormat('MMM d').format(_selectedDateRange!.end)}',
                                                  style: const TextStyle(
                                                    color: Color(0xFF12151C),
                                                    fontSize: 14,
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const Icon(
                                                Icons.calendar_today_rounded,
                                                color: Color(0xFF5A5C60),
                                                size: 20,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF6F6F6),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: const Color(0xFFE0E3E7),
                                          width: 1,
                                        ),
                                      ),
                                      child: DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          value: _selectedPredictionResult,
                                          hint: const Text(
                                            'Prediction Result',
                                            style: TextStyle(
                                              color: Color(0xFF12151C),
                                              fontSize: 14,
                                            ),
                                          ),
                                          items: const [
                                            DropdownMenuItem(
                                              value: 'All',
                                              child: Text(
                                                'All',
                                                style: TextStyle(
                                                  color: Color(0xFF12151C),
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Not megaloblastic',
                                              child: Text(
                                                '✅ Not megaloblastic',
                                                style: TextStyle(
                                                  color: Color(0xFF12151C),
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                            DropdownMenuItem(
                                              value: 'Megaloblastic',
                                              child: Text(
                                                '⚠️ Megaloblastic',
                                                style: TextStyle(
                                                  color: Color(0xFF12151C),
                                                  fontSize: 14,
                                                ),
                                              ),
                                            ),
                                          ],
                                          onChanged: (value) {
                                            setState(() {
                                              _selectedPredictionResult = value;
                                            });
                                            _filterPredictions();
                                          },
                                          isExpanded: true,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8.0,
                                            vertical: 8.0,
                                          ),
                                          icon: const Icon(
                                            Icons.keyboard_arrow_down_rounded,
                                            color: Color(0xFF5A5C60),
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                      ],
                    ),
                  ),
                ),
              ),
              Container(width: double.infinity, height: 1, color: const Color(0xFFE0E3E7)),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredPredictions.isEmpty
                    ? const Center(
                        child: Text(
                          'No predictions found.\nAdd patients and operations to see history.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16.0),
                        itemCount: _filteredPredictions.length,
                        itemBuilder: (context, index) {
                          final prediction = _filteredPredictions[index];
                          final isNotMegaloblastic = !prediction.isMegaloblastic;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Card(
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Row(
                                            children: [
                                              Image.asset(
                                                'assets/patient.png',
                                                width: 32,
                                                height: 40,
                                                fit: BoxFit.cover,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      prediction.patientName,
                                                      style: const TextStyle(
                                                        color: Color(0xFF12151C),
                                                        fontSize: 18,
                                                        fontWeight: FontWeight.bold,
                                                        letterSpacing: 0.2,
                                                      ),
                                                      overflow: TextOverflow.ellipsis,
                                                      maxLines: 2,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          height: 36,
                                          padding: const EdgeInsets.symmetric(horizontal: 10),
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: isNotMegaloblastic
                                                  ? [
                                                      const Color(0xFF249689),
                                                      const Color(0xFF39D2C0),
                                                    ]
                                                  : [
                                                      const Color(0xFFF87171),
                                                      const Color(0xFFEF4444),
                                                    ],
                                              begin: Alignment.topRight,
                                              end: Alignment.bottomLeft,
                                            ),
                                            borderRadius: BorderRadius.circular(18),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                isNotMegaloblastic
                                                    ? Icons.check_circle_rounded
                                                    : Icons.warning_rounded,
                                                color: Colors.white,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 3),
                                              Text(
                                                isNotMegaloblastic
                                                    ? 'Not megaloblastic'
                                                    : 'Megaloblastic',
                                                style: TextStyle(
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
                                    const Divider(color: Color(0xFFE0E3E7), thickness: 1),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.calendar_today_rounded,
                                                  color: Color(0xFF5A5C60),
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  prediction.formattedDate,
                                                  style: Theme.of(context).textTheme.bodyMedium
                                                      ?.copyWith(color: const Color(0xFF12151C)),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Icon(
                                                  prediction.inputType == 'Image'
                                                      ? Icons.image_rounded
                                                      : prediction.inputType == 'CSV'
                                                      ? Icons.table_chart_rounded
                                                      : Icons.edit_rounded,
                                                  color: const Color(0xFF5A5C60),
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  prediction.inputType,
                                                  style: Theme.of(context).textTheme.bodySmall
                                                      ?.copyWith(
                                                        color: const Color(0xFF5A5C60),
                                                        fontWeight: FontWeight.w500,
                                                        fontSize: 13,
                                                      ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            const Text(
                                              'Confidence Score',
                                              style: TextStyle(
                                                color: Color(0xFF5A5C60),
                                                fontSize: 12,
                                              ),
                                            ),
                                            Text(
                                              prediction.formattedProbability,
                                              style: TextStyle(
                                                color: isNotMegaloblastic
                                                    ? const Color(0xFF02CA79)
                                                    : const Color(0xFFE65454),
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton(
                                        onPressed: () {
                                          context.push('/prediction', extra: prediction);
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(0x4C105DFB),
                                          foregroundColor: const Color(0xFF105DFB),
                                          padding: const EdgeInsets.symmetric(vertical: 10.0),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(8),
                                            side: const BorderSide(
                                              color: Color(0xFF105DFB),
                                              width: 1,
                                            ),
                                          ),
                                          elevation: 0,
                                        ),
                                        child: const Text(
                                          'View Details',
                                          style: TextStyle(
                                            color: Color(0xFF105DFB),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
