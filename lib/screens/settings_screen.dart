import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';

// 15.1 Pantalla de Configuración con el gafete de perfil del usuario autenticado
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // dd/mm/aaaa hh:mm sin paquetes extra
  String _formatDate(DateTime? date) {
    if (date == null) return 'Sin dato';
    final d = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }

  // Cómo inició sesión: correo/contraseña o Google
  String _providers(User user) {
    final names = user.providerData.map((p) {
      switch (p.providerId) {
        case 'password':
          return 'Correo y contraseña';
        case 'google.com':
          return 'Google';
        case 'github.com':
          return 'GitHub';
        default:
          return p.providerId;
      }
    }).toSet();
    return names.isEmpty ? 'Sin dato' : names.join(', ');
  }

  // Iniciales para el avatar cuando no hay foto
  String _initials(User user) {
    final source = (user.displayName?.isNotEmpty ?? false) ? user.displayName! : (user.email ?? '?');
    final parts = source.split(RegExp(r'[ ._@]')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  // 15.2 Cerrar sesión y borrar todo el historial de pantallas
  Future<void> _logout(BuildContext context) async {
    // 16.9 Cierra sesión en Firebase y en Google
    await AuthService.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    // 15.3 Usuario con sesión iniciada en Firebase (null si no hay sesión)
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: user == null
          ? const Center(child: Text('No hay una sesión iniciada'))
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _ProfileBadge(
                  photoUrl: user.photoURL,
                  initials: _initials(user),
                  name: user.displayName?.isNotEmpty == true ? user.displayName! : 'Usuario de la biblioteca',
                  email: user.email ?? 'Sin correo',
                  uid: user.uid,
                  createdAt: _formatDate(user.metadata.creationTime),
                  lastSignIn: _formatDate(user.metadata.lastSignInTime),
                  provider: _providers(user),
                ),
                const SizedBox(height: 24),
                // 15.4 Cerrar sesión desde Configuración
                OutlinedButton.icon(
                  onPressed: () => _logout(context),
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text('Cerrar sesión', style: TextStyle(color: Colors.red)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    side: const BorderSide(color: Colors.red),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
    );
  }
}

// 15.5 Gafete de perfil: avatar, nombre, correo, UID y fechas
class _ProfileBadge extends StatelessWidget {
  const _ProfileBadge({
    required this.photoUrl,
    required this.initials,
    required this.name,
    required this.email,
    required this.uid,
    required this.createdAt,
    required this.lastSignIn,
    required this.provider,
  });

  final String? photoUrl;
  final String initials;
  final String name;
  final String email;
  final String uid;
  final String createdAt;
  final String lastSignIn;
  final String provider;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        children: [
          // Franja superior del gafete
          Container(
            width: double.infinity,
            color: Colors.blue,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: const Text(
              'GAFETE DE LECTOR',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2),
            ),
          ),
          const SizedBox(height: 20),
          // 15.6 Foto de Google si existe; si no, iniciales
          CircleAvatar(
            radius: 44,
            backgroundColor: Colors.blue.shade100,
            backgroundImage: photoUrl != null ? NetworkImage(photoUrl!) : null,
            child: photoUrl == null
                ? Text(initials, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blue.shade800))
                : null,
          ),
          const SizedBox(height: 12),
          Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(email, style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 16),
          const Divider(height: 1),
          _row(context, Icons.fingerprint, 'UID', uid, copyable: true),
          _row(context, Icons.event, 'Cuenta creada', createdAt),
          _row(context, Icons.login, 'Último inicio de sesión', lastSignIn),
          _row(context, Icons.verified_user, 'Método de acceso', provider),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value, {bool copyable = false}) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: Colors.blue),
      title: Text(label, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
      subtitle: Text(value, style: const TextStyle(fontSize: 14, color: Colors.black87)),
      // El UID se puede copiar al portapapeles
      trailing: copyable
          ? IconButton(
              tooltip: 'Copiar',
              icon: const Icon(Icons.copy, size: 18),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('UID copiado')));
              },
            )
          : null,
    );
  }
}
