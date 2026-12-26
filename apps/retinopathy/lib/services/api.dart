import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

/// An error message ready to be shown to the doctor.
class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Talks to the Flask server and keeps the access token of the signed-in doctor.
class Api {
  static const _tokenKey = 'access_token';

  /// Set in main.dart: opens the sign-in screen when the token is refused.
  static void Function() onSessionExpired = () {};

  static Future<String?> token() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);

  static Future<void> saveToken(String token) async =>
      (await SharedPreferences.getInstance()).setString(_tokenKey, token);

  static Future<void> signOut() async => (await SharedPreferences.getInstance()).remove(_tokenKey);

  static Future<dynamic> get(String path) => _send(http.Request('GET', _uri(path)));

  static Future<dynamic> post(String path, [Map<String, dynamic> body = const {}]) {
    final request = http.Request('POST', _uri(path))
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode(body);
    return _send(request);
  }

  static Future<dynamic> upload(String path, String field, Uint8List bytes, String filename) {
    final request = http.MultipartRequest('POST', _uri(path))
      ..files.add(http.MultipartFile.fromBytes(field, bytes, filename: filename));
    return _send(request);
  }

  static Uri _uri(String path) => Uri.parse('${AppConfig.serverUrl}$path');

  static Future<dynamic> _send(http.BaseRequest request) async {
    final savedToken = await token();
    if (savedToken != null) request.headers['Authorization'] = 'Bearer $savedToken';

    final http.Response response;
    try {
      response = await http.Response.fromStream(await request.send());
    } catch (_) {
      throw const ApiException('Cannot reach the server. Check the connection.');
    }

    dynamic data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ApiException('Unexpected server answer (${response.statusCode}).');
    }
    if (response.statusCode < 300) return data;

    if (response.statusCode == 401 && savedToken != null) {
      await signOut();
      onSessionExpired();
      throw const ApiException('Session expired, please sign in again.');
    }
    throw ApiException(data is Map && data['error'] is String ? data['error'] : 'Unknown error');
  }
}
