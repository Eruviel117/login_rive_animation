import 'package:flutter/material.dart';
//9.4 Importar Firebase Auth y el Login para cerrar sesión
import '../services/auth_service.dart';
import 'login_screen.dart';
import '../widgets/book_card.dart';
//13.7 Servicio con las peticiones a la API y formulario de crear/editar
import '../services/book_service.dart';
import 'book_form_screen.dart';
import 'settings_screen.dart';

// 12.1 StatefulWidget: la pantalla recuerda la búsqueda, la categoría elegida
// y la petición actual a la API (para poder repetirla con "Reintentar")
class BooksScreen extends StatefulWidget {
  const BooksScreen({super.key});

  // La URL base de la API ahora vive en BookService (lib/services/book_service.dart)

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

  // Categorías de la última lista recibida (las usa el botón +)
  Map<int, String> _lastCategories = {};

  @override
  void initState() {
    super.initState();
    _booksFuture = BookService.fetchBooks();
  }

  // 12.4 "Reintentar" (y recargar después de crear/editar/borrar)
  void _retry() {
    setState(() {
      _booksFuture = BookService.fetchBooks();
    });
  }

  // 14.7 Categorías id -> nombre, sacadas de los libros (para el formulario)
  Map<int, String> _categoryMap(List<dynamic> books) {
    final map = <int, String>{};
    for (final book in books) {
      final id = book['category']?['categoryId'];
      final name = book['category']?['name'];
      if (id != null && name != null) map[id] = name;
    }
    return map;
  }

  // 14.8 CREATE / UPDATE: abre el formulario; si regresa true, recarga la lista
  Future<void> _openForm(Map<int, String> categories, {Map<String, dynamic>? book}) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => BookFormScreen(book: book, categories: categories)),
    );
    if (changed == true && mounted) {
      _retry();
      _showMessage(book == null ? 'Libro agregado' : 'Libro actualizado');
    }
  }

  // 14.9 Opciones al tocar una tarjeta
  void _showOptions(Map<String, dynamic> book, Map<int, String> categories) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(book['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(book['author'] ?? ''),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Editar'),
              onTap: () {
                Navigator.pop(sheetContext);
                _openForm(categories, book: book);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Eliminar', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(sheetContext);
                _confirmDelete(book);
              },
            ),
          ],
        ),
      ),
    );
  }

  // 14.10 DELETE: confirmar antes de borrar
  Future<void> _confirmDelete(Map<String, dynamic> book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar libro'),
        content: Text('¿Seguro que quieres eliminar "${book['title']}"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancelar')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await BookService.deleteBook(book['bookId']);
      if (!mounted) return;
      _retry();
      _showMessage('Libro eliminado');
    } catch (e) {
      if (!mounted) return;
      _showMessage(e is BookApiException ? e.message : 'No se pudo conectar con el servidor.');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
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
    // 16.9 Cierra sesión en Firebase y en Google
    await AuthService.signOut();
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
          //15.7 Ir a Configuración (gafete de perfil)
          IconButton(
            tooltip: 'Configuración',
            icon: const Icon(Icons.settings),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          //9.5 Cerrar sesión en Firebase y regresar al Login
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      // 14.11 CREATE: botón + para agregar un libro
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(_lastCategories),
        icon: const Icon(Icons.add),
        label: const Text('Agregar'),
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
          _lastCategories = _categoryMap(books);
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
                        itemBuilder: (context, index) => BookCard(
                          book: filtered[index],
                          onTap: () => _showOptions(filtered[index], _categoryMap(books)),
                        ),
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
