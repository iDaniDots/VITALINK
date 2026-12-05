import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:auxilio_pmv/accounts.dart';
import 'package:auxilio_pmv/content.dart';
import 'package:auxilio_pmv/experience.dart';
import 'package:auxilio_pmv/main.dart';
import 'package:auxilio_pmv/state.dart';
import 'package:auxilio_pmv/visual.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<AppState> fresh() async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState(await SharedPreferences.getInstance());
    await s.load(); return s;
  }
  Future<void> tapVisible(WidgetTester tester, Finder target) async {
    await tester.scrollUntilVisible(target, 120, scrollable: find.descendant(
      of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    await tester.ensureVisible(target); await tester.pumpAndSettle();
    await tester.tap(target); await tester.pumpAndSettle();
  }
  test('El saludo abrevia sin cambiar el nombre del perfil', () {
    expect(greetingName('  Francisco Daniel Navarrete Castro  '), 'Francisco Daniel');
    expect(greetingName('Dani'), 'Dani');
    expect(greetingName('   '), 'Participante');
  });
  testWidgets('Inicio conserva saludo corto y permite llegar a la acción principal', (tester) async {
    tester.view.physicalSize = const Size(390, 844); tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh(); s.name = 'Francisco Daniel Navarrete Castro';
    await tester.pumpWidget(MaterialApp(home: Home(state: s))); await tester.pumpAndSettle();
    expect(find.text('Hola, Francisco Daniel'), findsOneWidget);
    expect(s.name, 'Francisco Daniel Navarrete Castro');
    final action = find.byKey(const ValueKey('home-continue'));
    await tester.scrollUntilVisible(action, 120, scrollable: find.descendant(
      of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    await tester.ensureVisible(action); await tester.pumpAndSettle();
    expect(action.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('Intentos antiguos y repasos conservan su significado al guardar', () {
    final old = Attempt.fromJson({'lesson': 'rcp', 'correct': 2, 'total': 4,
      'seconds': 20, 'date': '2026-10-30T10:00:00.000'});
    expect(old.reviewOnly, isFalse); expect(old.missedQuestions, isNull);
    final review = Attempt('rcp', 1, 2, 10, DateTime(2026),
      reviewOnly: true, missedQuestions: [3], practiceSteps: 2);
    final restored = Attempt.fromJson(review.toJson());
    expect(restored.reviewOnly, isTrue); expect(restored.missedQuestions, [3]);
    expect(restored.practiceSteps, 2); expect(restored.percentage, 50);
  });
  test('Ambiente y guía se guardan por cuenta sin mezclarse', () async {
    final s = await fresh();
    s.account = const AccountIdentity(uid: 'uno', email: 'uno@example.com', displayName: 'Uno');
    await s.load(); s.profileBackground = 2; s.guideCompanion = 1;
    s.onboardingComplete = true; s.useGooglePhoto = true; await s.save();
    s.account = const AccountIdentity(uid: 'dos', email: 'dos@example.com', displayName: 'Dos');
    await s.load(); expect(s.profileBackground, 0); expect(s.onboardingComplete, isFalse);
    s.account = const AccountIdentity(uid: 'uno', email: 'uno@example.com', displayName: 'Uno');
    await s.load(); expect(s.profileBackground, 2); expect(s.guideCompanion, 1);
    expect(s.useGooglePhoto, isTrue); expect(s.onboardingComplete, isTrue);
    await s.clear(); await s.load();
    expect(s.profileBackground, 0); expect(s.useGooglePhoto, isFalse);
  });
  test('Un perfil anterior conserva su bienvenida completada', () async {
    SharedPreferences.setMockInitialValues({'name': 'Dani'});
    final s = AppState(await SharedPreferences.getInstance()); await s.load();
    expect(s.onboardingComplete, isTrue);
  });
  testWidgets('Bienvenida móvil con texto ampliado guarda las tres elecciones', (tester) async {
    tester.view.physicalSize = const Size(390, 844); tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize); addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh(); bool done = false;
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.6)), child: child!),
      home: Scaffold(body: WelcomeSetup(state: s, onDone: () => done = true))));
    await tester.enterText(find.byKey(const ValueKey('setup-name')), 'Dani');
    await tapVisible(tester, find.byKey(const ValueKey('setup-next')));
    await tapVisible(tester, find.byKey(const ValueKey('setup-companion-1')));
    await tapVisible(tester, find.byKey(const ValueKey('setup-next')));
    await tapVisible(tester, find.byKey(const ValueKey('setup-lesson-torcedura')));
    await tapVisible(tester, find.byKey(const ValueKey('setup-next')));
    expect(done, isTrue); expect(s.name, 'Dani'); expect(s.guideCompanion, 1);
    expect(s.preferredLesson, 'torcedura'); expect(s.onboardingComplete, isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets('El estado inicial del muñeco se identifica como simulación', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DeviceStatusPanel())));
    expect(find.text('Muñeco en simulación'), findsOneWidget);
    expect(find.text('Muñeco conectado'), findsNothing);
  });
  testWidgets('Repaso dirigido muestra únicamente la pregunta solicitada', (tester) async {
    final s = await fresh(); final lesson = lessons.first;
    await tester.pumpWidget(MaterialApp(home: Quiz(state: s, lesson: lesson,
      practiceSeconds: 0, eventCount: 0, questionIndices: [1])));
    await tester.pumpAndSettle();
    expect(find.text('Repaso dirigido · Pregunta 1 de 1'), findsOneWidget);
    expect(find.text(lesson.questions[1].prompt), findsOneWidget);
    await tapVisible(tester, find.text(lesson.questions[1].options[lesson.questions[1].correct]));
    await tapVisible(tester, find.text('Comprobar respuesta'));
    await tapVisible(tester, find.text('Ver resultados'));
    expect(s.attempts.single.reviewOnly, isTrue); expect(s.attempts.single.total, 1);
    expect(s.attempts.single.missedQuestions, isEmpty);
    expect(s.attempts.single.eventCount, 0); expect(tester.takeException(), isNull);
  });
}
