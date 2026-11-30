import 'package:flutter/material.dart';

// 11.1 Tarjeta de un libro: portada (Supabase), título, autor, categoría y disponibilidad
class BookCard extends StatelessWidget {
  const BookCard({super.key, required this.book, this.onTap});

  // Un libro tal como llega del JSON de GET /books
  final Map<String, dynamic> book;

  // 14.6 Acción al tocar la tarjeta (abrir opciones de editar / eliminar)
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final String imageUrl = book['imageUrl'] ?? '';
    final String category = book['category']?['name'] ?? 'Sin categoría';
    final int quantity = book['availableQuantity'] ?? 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      // InkWell: efecto de toque y llamada a onTap
      child: InkWell(
        onTap: onTap,
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 11.2 Portada desde la URL pública de Supabase Storage
          Expanded(
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover,
              // Mientras descarga la imagen, un indicador de carga
              loadingBuilder: (context, child, progress) => progress == null
                  ? child
                  : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              // Si la URL está vacía o falla, un ícono en lugar de la portada
              errorBuilder: (context, error, stack) => Container(
                color: Colors.grey.shade200,
                child: const Icon(Icons.image_not_supported, size: 48, color: Colors.grey),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book['title'] ?? '',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  book['author'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                const SizedBox(height: 8),
                // 11.3 Categoría del libro
                _Tag(text: category, color: Colors.blue),
                const SizedBox(height: 6),
                // 11.4 Indicador de disponibilidad
                _availability(quantity),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  // Verde si hay ejemplares, naranja si quedan pocos (< 3), rojo si está agotado
  Widget _availability(int quantity) {
    if (quantity <= 0) {
      return const _Tag(text: 'Agotado', color: Colors.red);
    }
    if (quantity < 3) {
      return _Tag(text: 'Pocos ejemplares: $quantity', color: Colors.orange);
    }
    return _Tag(text: 'Disponibles: $quantity', color: Colors.green);
  }
}

// Etiqueta pequeña con fondo de color suave
class _Tag extends StatelessWidget {
  const _Tag({required this.text, required this.color});

  final String text;
  final MaterialColor color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: color.shade800, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}
