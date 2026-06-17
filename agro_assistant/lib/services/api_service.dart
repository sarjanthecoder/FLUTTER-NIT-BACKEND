import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class ApiService {
  static String _baseUrl = 'http://10.0.2.2:5000'; // Default emulator loopback

  static String get baseUrl => _baseUrl;
  static set baseUrl(String url) {
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    _baseUrl = url;
  }

  // Retrieve Firebase ID token dynamically to attach to HTTP authorization header
  static Future<String?> _getAuthToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      return await user.getIdToken();
    }
    return null;
  }

  // GET helper
  static Future<http.Response> get(String path) async {
    final token = await _getAuthToken();
    final headers = {
      if (token != null) 'Authorization': 'Bearer $token',
    };
    return await http.get(Uri.parse('$baseUrl$path'), headers: headers);
  }

  // POST helper
  static Future<http.Response> post(String path, Map<String, dynamic> body) async {
    final token = await _getAuthToken();
    final headers = {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
    return await http.post(
      Uri.parse('$baseUrl$path'),
      headers: headers,
      body: jsonEncode(body),
    );
  }
}
