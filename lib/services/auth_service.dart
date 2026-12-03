import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../firebase_options.dart';

class AuthService {
  static bool _googleInitialized = false;

  // Regresa true si entró, false si el usuario canceló.
  static Future<bool> signInWithGoogle() async {
    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider());
      return true;
    }

    final googleSignIn = GoogleSignIn.instance;
    if (!_googleInitialized) {
      // serverClientId = Client ID web; así Google entrega un idToken para Firebase
      await googleSignIn.initialize(serverClientId: googleServerClientId);
      _googleInitialized = true;
    }

    try {
      final account = await googleSignIn.authenticate();
      final idToken = account.authentication.idToken;

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      await FirebaseAuth.instance.signInWithCredential(credential);
      return true;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return false;
      rethrow;
    }
  }

  // También se cierra en Google para que la próxima vez pregunte qué cuenta usar
  static Future<void> signOut() async {
    await FirebaseAuth.instance.signOut();
    if (!kIsWeb && _googleInitialized) {
      await GoogleSignIn.instance.signOut();
    }
  }

  // Iniciar sesión con GitHub usando Firebase.
  // En Android abre la página de GitHub; en Web, una ventana emergente.
  static Future<void> signInWithGitHub() async {
    final githubProvider = GithubAuthProvider();
    githubProvider.addScope('read:user');
    githubProvider.addScope('user:email');
    // Mostrar siempre el selector de cuentas de GitHub
    githubProvider.setCustomParameters({'prompt': 'select_account'});

    if (kIsWeb) {
      await FirebaseAuth.instance.signInWithPopup(githubProvider);
    } else {
      await FirebaseAuth.instance.signInWithProvider(githubProvider);
    }
  }
}
