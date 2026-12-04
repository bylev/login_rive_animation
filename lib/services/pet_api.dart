import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ServerUnavailableException implements Exception {}

class PetApi {
  static String get baseUrl {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8090';
    }
    return 'http://localhost:8090';
  }

  static const _headers = {'Content-Type': 'application/json'};

  static Future<http.Response> _send(Future<http.Response> request) async {
    try {
      return await request.timeout(const Duration(seconds: 5));
    } catch (_) {
      throw ServerUnavailableException();
    }
  }

  //TODO: GET /pet
  static Future<List<dynamic>> getPets() async {
    final res = await _send(http.get(Uri.parse('$baseUrl/pet')));
    if (res.statusCode != 200) throw Exception('Error ${res.statusCode}');
    return jsonDecode(utf8.decode(res.bodyBytes)) as List<dynamic>;
  }

  //TODO: POST /pet
  static Future<void> createPet(Map<String, dynamic> pet) async {
    final res = await _send(
      http.post(
        Uri.parse('$baseUrl/pet'),
        headers: _headers,
        body: jsonEncode(pet),
      ),
    );
    if (res.statusCode != 201) {
      throw Exception('Error ${res.statusCode} al crear');
    }
  }

  //TODO: PUT /pet/{id}
  static Future<void> updatePet(int id, Map<String, dynamic> pet) async {
    final res = await _send(
      http.put(
        Uri.parse('$baseUrl/pet/$id'),
        headers: _headers,
        body: jsonEncode(pet),
      ),
    );
    if (res.statusCode != 200) {
      throw Exception('Error ${res.statusCode} al editar');
    }
  }

  //TODO: DELETE /pet/{id}
  static Future<void> deletePet(int id) async {
    final res = await _send(http.delete(Uri.parse('$baseUrl/pet/$id')));
    if (res.statusCode != 204) {
      throw Exception('Error ${res.statusCode} al eliminar');
    }
  }
}
