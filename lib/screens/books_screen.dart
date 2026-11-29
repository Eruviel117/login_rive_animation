import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
//9.4 Importar Firebase Auth y el Login para cerrar sesión
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import '../widgets/book_card.dart';

// 12.1 StatefulWidget: la pantalla recuerda la búsqueda, la categoría elegida
// y la petición actual a la API (para poder repetirla con "Reintentar")
class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  // 6.1 Parámetro clave: URL base de la API library-backend (puerto 8091)
  // - Web (Chrome): http://localhost:8091
  // - Emulador Android: http://10.0.2.2:8091 (10.0.2.2 apunta a la PC desde el emulador)
  // - Celular físico: usar la IP de tu computadora (ej. http://192.168.1.X:8091)
  // 10.2 URL indicada al correr la app (celular físico), por ejemplo:
  //      flutter run --dart-define=API_URL=http://localhost:8091  (con adb reverse)
  static const String _apiUrl = String.fromEnvironment('API_URL');

  // 10.1 Si no se indicó API_URL, se elige automáticamente según la plataforma
  static String get baseUrl {
    if (_apiUrl.isNotEmpty) return _apiUrl;
    return (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
        ? 'http://10.0.2.2:8091'
        : 'http://localhost:8091';
  }

  @override
  State<BooksScreen> createState() => _BooksScreenState();
}

class _BooksScreenState extends State<BooksScreen> {
  static const String _allCategories = 'Todas';

  // 12.2 La petición se guarda en una variable para no repetirla en cada build
  late Future<List<dynamic>> _booksFuture;

  // 12.3 Texto del buscador y categoría seleccionada
  String _query = '';
  String _selectedCategory = _allCategories;

  @override
  void initState() {
    super.initState();
    _booksFuture = fetchBooks();
  }

  // 6.2 Función para pedir la lista de libros al endpoint GET /books
  Future<List<dynamic>> fetchBooks() async {
    // Si el servidor no responde en 8 segundos, se considera no disponible
    final response = await http
        .get(Uri.parse('${BooksScreen.baseUrl}/books'))
        .timeout(const Duration(seconds: 8));

    if (response.statusCode == 200) {
      // utf8.decode para que se vean bien los acentos (ñ, á, é...)
      return jsonDecode(utf8.decode(response.bodyBytes));
    } else {
      throw Exception('El servidor respondió ${response.statusCode}');
    }
  }

  // 12.4 "Reintentar": vuelve a lanzar la petición y redibuja
  void _retry() {
    setState(() {
      _booksFuture = fetchBooks();
    });
  }

  // 12.5 Aplica el buscador (por título) y el filtro de categoría
  List<dynamic> _filter(List<dynamic> books) {
    final query = _query.trim().toLowerCase();
    return books.where((book) {
      final title = (book['title'] ?? '').toString().toLowerCase();
      final category = book['category']?['name'] ?? '';
      final matchesQuery = query.isEmpty || title.contains(query);
      final matchesCategory =
          _selectedCategory == _allCategories || category == _selectedCategory;
      return matchesQuery && matchesCategory;
    }).toList();
  }

  // Categorías que existen en los libros recibidos, ordenadas, con "Todas" al inicio
  List<String> _categoriesOf(List<dynamic> books) {
    final names = books
        .map((book) => (book['category']?['name'] ?? '').toString())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return [_allCategories, ...names];
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catálogo de libros'),
        actions: [
          //9.5 Cerrar sesión en Firebase y regresar al Login
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      // 6.3 FutureBuilder: espera la respuesta de la API y dibuja el resultado
      body: FutureBuilder<List<dynamic>>(
        future: _booksFuture,
        builder: (context, snapshot) {
          // Mientras responde el servidor, mostrar indicador de carga
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 12.6 Servidor apagado o sin conexión: vista amigable con "Reintentar"
          if (snapshot.hasError) {
            return _ServerUnavailableView(onRetry: _retry);
          }

          final books = snapshot.data ?? [];
          final categories = _categoriesOf(books);
          final filtered = _filter(books);

          return Column(
            children: [
              // 12.7 Buscador por título
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Buscar por título',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    isDense: true,
                  ),
                ),
              ),
              // 12.8 Chips para filtrar por categoría
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final category in categories)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(category),
                          selected: _selectedCategory == category,
                          onSelected: (_) => setState(() => _selectedCategory = category),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('No se encontraron libros'))
                    // 11.5 Cuadrícula de tarjetas: columnas de máximo 220 px (2 en celular)
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          childAspectRatio: 0.52,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) => BookCard(book: filtered[index]),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// 12.9 Vista que reemplaza "ClientException: Failed to fetch"
class _ServerUnavailableView extends StatelessWidget {
  const _ServerUnavailableView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off, size: 72, color: Colors.grey.shade500),
            const SizedBox(height: 16),
            const Text(
              'Servidor no disponible',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'No pudimos conectar con la biblioteca. Revisa tu conexión o intenta más tarde.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
