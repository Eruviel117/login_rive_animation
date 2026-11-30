import 'package:flutter/material.dart';
import '../services/book_service.dart';

// 14.1 Formulario para CREAR (book == null) o EDITAR (book != null) un libro
class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.book, required this.categories});

  // Libro a editar; null cuando se está creando uno nuevo
  final Map<String, dynamic>? book;

  // Categorías disponibles: id -> nombre (salen de los libros del catálogo)
  final Map<int, String> categories;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  // 14.2 GlobalKey para validar todos los campos con _formKey.currentState!.validate()
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _authorCtrl;
  late final TextEditingController _isbnCtrl;
  late final TextEditingController _quantityCtrl;
  late final TextEditingController _imageCtrl;
  int? _categoryId;
  bool _isSaving = false;

  bool get _isEditing => widget.book != null;

  @override
  void initState() {
    super.initState();
    // 14.3 Al editar, los campos empiezan con los datos actuales del libro
    final b = widget.book;
    _titleCtrl = TextEditingController(text: b?['title'] ?? '');
    _authorCtrl = TextEditingController(text: b?['author'] ?? '');
    _isbnCtrl = TextEditingController(text: b?['isbn'] ?? '');
    _quantityCtrl = TextEditingController(text: '${b?['availableQuantity'] ?? 1}');
    _imageCtrl = TextEditingController(text: b?['imageUrl'] ?? '');
    _categoryId = b?['categoryId'] ?? b?['category']?['categoryId'];
    if (_categoryId != null && !widget.categories.containsKey(_categoryId)) {
      _categoryId = null;
    }
  }

  // 14.4 Guardar: valida, arma el JSON y llama POST o PUT
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();

    final quantity = int.parse(_quantityCtrl.text.trim());
    final imageUrl = _imageCtrl.text.trim();

    // Mismas llaves que la clase Book de Spring Boot
    final body = {
      'title': _titleCtrl.text.trim(),
      'author': _authorCtrl.text.trim(),
      'isbn': _isbnCtrl.text.trim(),
      'categoryId': _categoryId,
      'availableQuantity': quantity,
      'available': quantity > 0,
      'imageUrl': imageUrl.isEmpty ? null : imageUrl,
    };

    setState(() => _isSaving = true);
    try {
      if (_isEditing) {
        await BookService.updateBook(widget.book!['bookId'], body);
      } else {
        await BookService.createBook(body);
      }
      if (!mounted) return;
      // true = hubo cambios; el catálogo recarga la lista
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      final message = e is BookApiException ? e.message : 'No se pudo conectar con el servidor.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  InputDecoration _decoration(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  // 14.14 Portada a partir de la URL escrita; si está vacía o falla, un aviso
  Widget _coverPreview(String url) {
    Widget placeholder(IconData icon, String text) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: Colors.grey),
            const SizedBox(height: 6),
            Text(text, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade700)),
          ],
        );

    return Center(
      child: Container(
        width: 140,
        height: 200,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
        ),
        child: url.isEmpty || !url.startsWith('http')
            ? placeholder(Icons.image_outlined, 'Vista previa\nde la portada')
            : Image.network(
                url,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                errorBuilder: (context, error, stack) =>
                    placeholder(Icons.broken_image_outlined, 'No se pudo\ncargar la imagen'),
              ),
      ),
    );
  }

  String? _required(String? value) =>
      (value == null || value.trim().isEmpty) ? 'Campo obligatorio' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEditing ? 'Editar libro' : 'Nuevo libro')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _titleCtrl,
              decoration: _decoration('Título', Icons.menu_book),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _authorCtrl,
              decoration: _decoration('Autor', Icons.person),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _isbnCtrl,
              decoration: _decoration('ISBN (opcional)', Icons.qr_code),
            ),
            const SizedBox(height: 12),
            // 14.5 Lista desplegable de categorías
            DropdownButtonFormField<int>(
              initialValue: _categoryId,
              decoration: _decoration('Categoría', Icons.category),
              items: [
                for (final entry in widget.categories.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (value) => setState(() => _categoryId = value),
              validator: (value) => value == null ? 'Elige una categoría' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _quantityCtrl,
              keyboardType: TextInputType.number,
              decoration: _decoration('Ejemplares disponibles', Icons.inventory_2),
              validator: (value) {
                final n = int.tryParse(value?.trim() ?? '');
                if (n == null || n < 0) return 'Escribe un número entero (0 o más)';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _imageCtrl,
              keyboardType: TextInputType.url,
              decoration: _decoration('URL de la portada (Supabase)', Icons.image,
                  hint: 'https://...supabase.co/storage/v1/object/public/productos/...'),
              // 14.12 Redibujar para actualizar la vista previa mientras se escribe la URL
              onChanged: (_) => setState(() {}),
              validator: (value) {
                final v = value?.trim() ?? '';
                if (v.isNotEmpty && !v.startsWith('http')) return 'Debe ser un enlace (https://...)';
                return null;
              },
            ),
            const SizedBox(height: 12),
            // 14.13 Vista previa de la portada antes de guardar
            _coverPreview(_imageCtrl.text.trim()),
            const SizedBox(height: 24),
            MaterialButton(
              height: 50,
              color: Colors.blue,
              disabledColor: Colors.blue,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : Text(
                      _isEditing ? 'Guardar cambios' : 'Agregar libro',
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _isbnCtrl.dispose();
    _quantityCtrl.dispose();
    _imageCtrl.dispose();
    super.dispose();
  }
}
