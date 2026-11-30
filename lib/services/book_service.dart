import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

// 13.1 Servicio con todas las peticiones a library-backend (/books).
// Las pantallas no arman URLs ni headers: solo llaman a estos métodos.
class BookService {
  // 6.1 / 10.1 / 10.2 URL base de la API library-backend (puerto 8091)
  // - Celular físico: flutter run --dart-define=API_URL=http://localhost:8091 (con adb reverse)
  // - Emulador Android: http://10.0.2.2:8091
  // - Web (Chrome): http://localhost:8091
  static const String _apiUrl = String.fromEnvironment('API_URL');

  static String get baseUrl {
    if (_apiUrl.isNotEmpty) return _apiUrl;
    return (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        ? 'http://10.0.2.2:8091'
        : 'http://localhost:8091';
  }

  static const Duration _timeout = Duration(seconds: 8);

  // 6.2 READ: GET /books (público, no necesita token)
  static Future<List<dynamic>> fetchBooks() async {
    final response = await http.get(Uri.parse('$baseUrl/books')).timeout(_timeout);
    if (response.statusCode == 200) {
      // utf8.decode para que se vean bien los acentos (ñ, á, é...)
      return jsonDecode(utf8.decode(response.bodyBytes));
    }
    throw BookApiException(response.statusCode);
  }

  // 13.2 CREATE: POST /books (requiere token de Firebase)
  static Future<void> createBook(Map<String, dynamic> book) async {
    final response = await http
        .post(Uri.parse('$baseUrl/books'), headers: await _authHeaders(), body: jsonEncode(book))
        .timeout(_timeout);
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw BookApiException(response.statusCode);
    }
  }

  // 13.3 UPDATE: PUT /books/{id} (requiere token de Firebase)
  static Future<void> updateBook(int id, Map<String, dynamic> book) async {
    final response = await http
        .put(Uri.parse('$baseUrl/books/$id'), headers: await _authHeaders(), body: jsonEncode(book))
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw BookApiException(response.statusCode);
    }
  }

  // 13.4 DELETE: DELETE /books/{id} (requiere token de Firebase)
  static Future<void> deleteBook(int id) async {
    final response = await http
        .delete(Uri.parse('$baseUrl/books/$id'), headers: await _authHeaders())
        .timeout(_timeout);
    if (response.statusCode != 200) {
      throw BookApiException(response.statusCode);
    }
  }

  // 13.5 Headers con el token del usuario de Firebase.
  // Spring Boot lo valida (firma de Google, expiración, emisor y audiencia).
  static Future<Map<String, String>> _authHeaders() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    if (token == null) {
      throw BookApiException(401);
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }
}

// 13.6 Error de la API con un mensaje entendible para el usuario
class BookApiException implements Exception {
  BookApiException(this.statusCode);

  final int statusCode;

  String get message {
    switch (statusCode) {
      case 401:
        return 'Tu sesión expiró. Vuelve a iniciar sesión.';
      case 404:
        return 'El libro ya no existe.';
      case 409:
      case 500:
        return 'No se pudo completar. El libro puede tener préstamos registrados.';
      default:
        return 'Error del servidor ($statusCode). Intenta de nuevo.';
    }
  }

  @override
  String toString() => message;
}
