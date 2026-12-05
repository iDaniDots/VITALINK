import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:auxilio_pmv/accounts.dart';
import 'package:auxilio_pmv/auth_pages.dart';
import 'package:auxilio_pmv/main.dart';
import 'package:auxilio_pmv/state.dart';

const dani = AccountIdentity(uid: 'dani', email: 'dani@example.com', displayName: 'Dani');
const itzel = AccountIdentity(uid: 'itzel', email: 'itzel@example.com', displayName: 'Itzel');
class FakeAccounts extends AccountService {
  AccountIdentity? identity;
  String? failure;
  int loginCalls = 0, registerCalls = 0, googleCalls = 0;
  String? resetEmail;
  Completer<AccountIdentity>? pendingGoogle;
  @override
  bool get available => true;
  @override
  AccountIdentity? get current => identity;
  @override
  Future<AccountIdentity> login(String email, String password) async {
    loginCalls++;
    if (failure != null) throw AccountFailure(failure!);
    return identity = dani;
  }
  @override
  Future<AccountIdentity> register(String name, String email, String password) async {
    registerCalls++;
    if (failure != null) throw AccountFailure(failure!);
    return identity = AccountIdentity(uid: 'dani', email: email.trim(), displayName: name.trim());
  }
  @override
  Future<AccountIdentity> googleLogin() async {
    googleCalls++;
    if (pendingGoogle != null) return identity = await pendingGoogle!.future;
    if (failure != null) throw AccountFailure(failure!);
    return identity = dani;
  }
  @override
  Future<void> resetPassword(String email) async {
    if (failure != null) throw AccountFailure(failure!);
    resetEmail = email.trim();
  }
  @override
  Future<void> logout() async { identity = null; }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<AppState> fresh(FakeAccounts accounts, [Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    final state = AppState(await SharedPreferences.getInstance(), accounts: accounts);
    await state.load();
    return state;
  }
  Future<void> visibleTap(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(target, 160,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }
  void mobile(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }
  test('Cuentas e invitado conservan historiales separados al cambiar y cerrar sesión', () async {
    final service = FakeAccounts();
    final s = await fresh(service, {'name': 'Invitado anterior', 'studied': ['rcp'], 'textScale': 1.4});
    await s.enterAccount(dani);
    expect(s.name, 'Dani'); expect(s.studied, isEmpty); expect(s.textScale, 1.4);
    s.studied.add('torcedura');
    s.attempts.add(Attempt('torcedura', 3, 4, 30, DateTime(2026, 10, 30)));
    await s.save();
    await s.enterAccount(itzel);
    expect(s.name, 'Itzel'); expect(s.attempts, isEmpty); expect(s.studied, isEmpty);
    await s.enterAccount(dani);
    expect(s.attempts.single.correct, 3); expect(s.studied, {'torcedura'});
    await s.logout();
    expect(s.signedIn, isFalse); expect(s.name, 'Invitado anterior'); expect(s.studied, {'rcp'});
    expect(s.attempts, isEmpty);
  });
  test('Borrar datos de una cuenta no borra los de otras cuentas ni al invitado', () async {
    final s = await fresh(FakeAccounts(), {'name': 'Invitado'});
    await s.enterAccount(dani); s.bio = 'Perfil Dani'; await s.save();
    await s.enterAccount(itzel); s.bio = 'Perfil Itzel'; await s.save(); await s.clear();
    await s.enterAccount(dani); expect(s.bio, 'Perfil Dani');
    await s.logout(); expect(s.name, 'Invitado');
    await s.enterAccount(itzel); expect(s.bio, '');
  });
  test('Restaurar sesión usa el UID de Firebase y nunca la última cuenta local', () async {
    final service = FakeAccounts()..identity = dani;
    final s = await fresh(service, {'name': 'Invitado'});
    await s.restoreSession(); expect(s.account?.uid, 'dani');
    await s.logout();
    final recovered = AppState(s.prefs, accounts: FakeAccounts());
    await recovered.load(); await recovered.restoreSession();
    expect(recovered.signedIn, isFalse); expect(recovered.name, 'Invitado');
  });
  test('Sin Firebase configurado no se aceptan credenciales ni se simula Google', () async {
    final s = AccountService();
    expect(s.available, isFalse);
    await expectLater(s.login('dani@example.com', 'test-password'), throwsA(isA<AccountFailure>()));
    await expectLater(s.googleLogin(), throwsA(isA<AccountFailure>()));
    expect(s.current, isNull);
  });
  testWidgets('Registro valida confirmación antes de crear cuenta', (tester) async {
    mobile(tester);
    final service = FakeAccounts(); final s = await fresh(service);
    await tester.pumpWidget(MaterialApp(home: Access(state: s, register: true)));
    await tester.enterText(find.byKey(const ValueKey('account-name')), 'Dani');
    await tester.enterText(find.byKey(const ValueKey('account-email')), 'dani@example.com');
    await tester.enterText(find.byKey(const ValueKey('account-password')), 'password-123');
    await tester.scrollUntilVisible(find.byKey(const ValueKey('account-confirmation')), 160,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    await tester.enterText(find.byKey(const ValueKey('account-confirmation')), 'otra-clave');
    await visibleTap(tester, find.byKey(const ValueKey('account-submit')));
    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    expect(service.registerCalls, 0); expect(s.signedIn, isFalse);
  });
  testWidgets('Acceso incorrecto conserva formulario y muestra mensaje sin abrir Inicio', (tester) async {
    mobile(tester);
    final service = FakeAccounts()..failure = 'El correo o la contraseña no son correctos.';
    final s = await fresh(service);
    await tester.pumpWidget(MaterialApp(home: Access(state: s, register: false)));
    await tester.enterText(find.byKey(const ValueKey('account-email')), 'dani@example.com');
    await tester.enterText(find.byKey(const ValueKey('account-password')), 'incorrecta');
    await visibleTap(tester, find.byKey(const ValueKey('account-submit')));
    expect(find.byKey(const ValueKey('account-error')), findsOneWidget);
    expect(service.loginCalls, 1); expect(s.signedIn, isFalse); expect(find.byType(Home), findsNothing);
  });
  testWidgets('Google bloquea dobles envíos y permite reintentar una cancelación', (tester) async {
    mobile(tester);
    final pending = Completer<AccountIdentity>();
    final service = FakeAccounts()..pendingGoogle = pending;
    final s = await fresh(service);
    await tester.pumpWidget(MaterialApp(home: Access(state: s, register: false)));
    await tester.ensureVisible(find.byKey(const ValueKey('google-sign-in')));
    await tester.tap(find.byKey(const ValueKey('google-sign-in'))); await tester.pump();
    final button = tester.widget<OutlinedButton>(find.byKey(const ValueKey('google-sign-in')));
    expect(button.onPressed, isNull); expect(service.googleCalls, 1);
    pending.completeError(const AccountFailure('Se canceló el acceso con Google. Puedes volver a intentarlo.'));
    await tester.pumpAndSettle();
    expect(s.signedIn, isFalse);
    expect(tester.widget<OutlinedButton>(find.byKey(const ValueKey('google-sign-in'))).onPressed, isNotNull);
  });
  testWidgets('Recuperación muestra confirmación genérica sin revelar cuentas', (tester) async {
    final service = FakeAccounts(); final s = await fresh(service);
    await tester.pumpWidget(MaterialApp(home: PasswordRecovery(state: s, initialEmail: 'dani@example.com')));
    await visibleTap(tester, find.text('Enviar enlace de recuperación'));
    expect(service.resetEmail, 'dani@example.com');
    expect(find.textContaining('Si este correo tiene una cuenta compatible'), findsOneWidget);
  });
  testWidgets('Acceso correcto abre Inicio y no escribe contraseñas en preferencias', (tester) async {
    mobile(tester);
    final service = FakeAccounts(); final s = await fresh(service);
    await tester.pumpWidget(MaterialApp(home: Access(state: s, register: false)));
    await tester.enterText(find.byKey(const ValueKey('account-email')), 'dani@example.com');
    await tester.enterText(find.byKey(const ValueKey('account-password')), 'password-123');
    await visibleTap(tester, find.byKey(const ValueKey('account-submit')));
    expect(find.byType(Home), findsOneWidget); expect(s.account?.uid, 'dani');
    expect(s.prefs.getKeys().any((key) => key.toLowerCase().contains('password')), isFalse);
    expect(s.prefs.getKeys().map((key) => s.prefs.get(key).toString()).any((value) => value.contains('password-123')), isFalse);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Registro con texto ampliado conserva controles accesibles', (tester) async {
    mobile(tester);
    final s = await fresh(FakeAccounts());
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)), child: child!),
      home: Access(state: s, register: true)));
    await visibleTap(tester, find.byKey(const ValueKey('account-submit')));
    expect(tester.takeException(), isNull);
  });
}
