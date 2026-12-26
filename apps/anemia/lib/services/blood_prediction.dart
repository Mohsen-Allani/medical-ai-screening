import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/doctor.dart';
import '../models/prediction.dart';
import '../widgets/messages.dart';
import 'api.dart';

/// Sends blood values to the model. The result is saved only when a visit is given.
/// If the file has several rows, the first one is used.
Future<Prediction> predictFromCsv(
  Uint8List csvBytes, {
  required String inputType,
  required Map<String, String> inputs,
  Map<String, String> optionalFields = const {},
  String? patientId,
  String? visitId,
}) async {
  final answer = await Api.upload('/predict', 'file', csvBytes, 'blood_values.csv');
  final result = answer['results'] == null ? answer : answer['results'][0];

  final now = DateTime.now().toUtc();
  final operation = {
    'operationId': 'operation_${now.millisecondsSinceEpoch}',
    'inputType': inputType,
    'result': result['prediction'],
    'probability': result['probability'],
    'createdAt': now.toIso8601String(),
    'inputs': inputs,
    'optionalFields': optionalFields,
  };
  if (patientId == null || visitId == null) return Prediction.fromJson(operation);

  final saved = await Api.post('/save_operation', {
    'patientId': patientId,
    'visitId': visitId,
    'operation': operation,
  });
  return Prediction.fromJson({
    ...operation,
    'patientId': patientId,
    'patientName': saved['patientName'],
    'visitId': visitId,
  });
}

/// Opens the waiting screen when a pending doctor has used every trial.
Future<void> leaveAfterLastTrial(BuildContext context) async {
  final doctor = await Doctor.load();
  if (!context.mounted || doctor.isApproved || doctor.trialsLeft > 0) return;
  showMessage(context, 'This was your last trial operation.');
  context.go('/waiting-for-approval');
}
