import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../firebase_options.dart';

// 16.1 Servicio de autenticación: inicio de sesión con Google y cierre de sesión
class AuthService {
  static bool _googleInitialized = false;

  // 16.2 Inicia sesión con Google y luego en Firebase.
  // Regresa true si entró, false si el usuario canceló.
  static Future<bool> signInWithGoogle() async {
    // En Web (Chrome) Firebase abre una ventana emergente de Google
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      return true;
    }

    // En Android se usa el paquete google_sign_in (selector de cuentas del celular)
    final googleSignIn = GoogleSignIn.instance;
    if (!_googleInitialized) {
      // serverClientId = Client ID web; así Google entrega un idToken para Firebase
      await googleSignIn.initialize(serverClientId: googleServerClientId);
      _googleInitialized = true;
    }

    try {
      // 16.3 El usuario elige su cuenta de Google
      final account = await googleSignIn.authenticate();
      final idToken = account.authentication.idToken;

      // 16.4 Con el idToken de Google se crea la credencial de Firebase
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await FirebaseAuth.instance.signInWithCredential(credential);
      return true;
    } on GoogleSignInException catch (e) {
      // Cerró el selector de cuentas: no es un error
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      rethrow;
    }
  }

  // 16.5 Cerrar sesión en Firebase y también en Google
  // (así la próxima vez vuelve a preguntar qué cuenta usar)
  static Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!kIsWeb && _googleInitialized) {
      await GoogleSignIn.instance.signOut();
    }
  }
}
