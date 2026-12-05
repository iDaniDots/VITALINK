import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'firebase_options.dart';

/// Identidad mínima. Las contraseñas y los tokens los gestiona Firebase.
class AccountIdentity {
  const AccountIdentity({required this.uid, required this.email,
    required this.displayName, this.emailVerified = false, this.google = false, this.photoUrl});
  final String uid, email, displayName;
  final bool emailVerified, google;
  final String? photoUrl;
  factory AccountIdentity.fromUser(User user) => AccountIdentity(
    uid: user.uid, email: user.email ?? '', displayName: user.displayName ?? '',
    emailVerified: user.emailVerified, photoUrl: user.photoURL,
    google: user.providerData.any((p) => p.providerId == 'google.com'));
}

class AccountFailure implements Exception {
  const AccountFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class AccountService {
  FirebaseAuth? _auth;
  Future<void>? _googleInitialization;
  bool get available => _auth != null;
  AccountIdentity? get current => _auth?.currentUser == null ? null :
    AccountIdentity.fromUser(_auth!.currentUser!);

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _auth = FirebaseAuth.instance;
      // Esperar la recuperación inicial de la sesión, especialmente en web.
      await _auth!.authStateChanges().first;
    } catch (_) {
      // Un proyecto sin configurar puede seguir usándose como invitado.
      _auth = null;
    }
  }

  FirebaseAuth get _client {
    if (_auth == null) {
      throw const AccountFailure('Las cuentas aún no están habilitadas en esta versión. Puedes probar VITALINK como invitado.');
    }
    return _auth!;
  }

  Future<AccountIdentity> login(String email, String password) async {
    try {
      final result = await _client.signInWithEmailAndPassword(
        email: email.trim(), password: password);
      return AccountIdentity.fromUser(result.user!);
    } on FirebaseAuthException catch (e) { throw AccountFailure(accountError(e.code)); }
  }

  Future<AccountIdentity> register(String name, String email, String password) async {
    try {
      final result = await _client.createUserWithEmailAndPassword(
        email: email.trim(), password: password);
      final user = result.user!;
      // Una falla al actualizar el nombre no debe ocultar que la cuenta se creó.
      try { await user.updateDisplayName(name.trim()); } on FirebaseAuthException catch (_) { /* Se conserva el alias local. */ }
      return AccountIdentity(uid: user.uid, email: user.email ?? email.trim(),
        displayName: name.trim(), emailVerified: user.emailVerified);
    } on FirebaseAuthException catch (e) { throw AccountFailure(accountError(e.code)); }
  }

  Future<AccountIdentity> googleLogin() async {
    final auth = _client;
    try {
      UserCredential result;
      if (kIsWeb) {
        result = await auth.signInWithPopup(GoogleAuthProvider()
          ..setCustomParameters({'prompt': 'select_account'}));
      } else {
        if (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.macOS) {
          throw const AccountFailure('En este dispositivo utiliza correo y contraseña.');
        }
        _googleInitialization ??= GoogleSignIn.instance.initialize();
        try { await _googleInitialization; } catch (_) { _googleInitialization = null; rethrow; }
        final account = await GoogleSignIn.instance.authenticate();
        final token = account.authentication.idToken;
        if (token == null) throw const AccountFailure('Google no pudo confirmar tu identidad. Inténtalo de nuevo.');
        result = await auth.signInWithCredential(GoogleAuthProvider.credential(idToken: token));
      }
      return AccountIdentity.fromUser(result.user!);
    } on FirebaseAuthException catch (e) { throw AccountFailure(accountError(e.code)); }
    on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AccountFailure('Se canceló el acceso con Google. Puedes volver a intentarlo.');
      }
      throw const AccountFailure('No se pudo entrar con Google. Revisa tu conexión; si continúa, el equipo debe revisar la configuración de Google.');
    }
  }

  Future<void> resetPassword(String email) async {
    try { await _client.sendPasswordResetEmail(email: email.trim()); }
    on FirebaseAuthException catch (e) {
      // No revelar si una dirección tiene cuenta.
      if (e.code != 'user-not-found') throw AccountFailure(accountError(e.code));
    }
  }
  Future<void> sendVerification() async {
    try {
      final user = _client.currentUser;
      if (user == null) throw const AccountFailure('Inicia sesión para verificar tu correo.');
      if (!user.emailVerified) await user.sendEmailVerification();
    } on FirebaseAuthException catch (e) { throw AccountFailure(accountError(e.code)); }
  }
  Future<AccountIdentity?> refresh() async {
    try { await _client.currentUser?.reload(); return current; }
    on FirebaseAuthException catch (e) { throw AccountFailure(accountError(e.code)); }
  }
  Future<void> logout() async {
    try { if (_auth != null) await _auth!.signOut(); }
    on FirebaseAuthException catch (e) { throw AccountFailure(accountError(e.code)); }
    if (!kIsWeb && _googleInitialization != null) {
      try { await GoogleSignIn.instance.signOut(); } catch (_) { /* Firebase ya cerró la sesión. */ }
    }
  }
}

String accountError(String code) => switch (code) {
  'invalid-email' => 'Escribe un correo electrónico válido.',
  'invalid-credential' || 'wrong-password' || 'user-not-found' => 'El correo o la contraseña no son correctos.',
  'email-already-in-use' => 'Ese correo ya tiene una cuenta. Inicia sesión o recupera tu contraseña.',
  'weak-password' => 'Elige una contraseña más segura de al menos 8 caracteres.',
  'user-disabled' => 'Esta cuenta está deshabilitada. Contacta al equipo de VITALINK.',
  'too-many-requests' => 'Se hicieron demasiados intentos. Espera unos minutos y vuelve a probar.',
  'network-request-failed' => 'No hay conexión. Revisa tu internet y vuelve a intentarlo.',
  'popup-closed-by-user' || 'cancelled-popup-request' => 'Se canceló el acceso con Google. Puedes volver a intentarlo.',
  'popup-blocked' => 'Permite las ventanas emergentes para entrar con Google.',
  'account-exists-with-different-credential' => 'Ese correo ya usa otro método de acceso. Entra con el método con el que creaste tu cuenta.',
  'operation-not-allowed' || 'unauthorized-domain' || 'configuration-not-found' => 'Este método de acceso aún no está habilitado. El equipo debe revisar la configuración de las cuentas.',
  'requires-recent-login' || 'user-token-expired' => 'Vuelve a iniciar sesión para continuar.',
  _ => 'No se pudo completar la solicitud. Inténtalo de nuevo.',
};
