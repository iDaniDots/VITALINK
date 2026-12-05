import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:auxilio_pmv/main.dart';
import 'package:auxilio_pmv/content.dart';
import 'package:auxilio_pmv/state.dart';
import 'package:auxilio_pmv/learning.dart';
import 'package:auxilio_pmv/illustrations.dart';
import 'package:auxilio_pmv/progress.dart';
import 'package:auxilio_pmv/library_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<AppState> fresh() async {
    SharedPreferences.setMockInitialValues({});
    return AppState(await SharedPreferences.getInstance());
  }
  // La lista principal contiene el desplazamiento de la página.
  // Los TextField añaden Scrollable internos que no debemos seleccionar.
  Finder pageScroll() => find.descendant(
    of: find.byType(ListView).first, matching: find.byType(Scrollable)).first;
  Future<void> tapVisible(WidgetTester tester, Finder target) async {
    // ListView construye sus hijos de forma diferida. Primero se desplaza
    // hasta construir el objetivo y después espera el diseño final.
    await tester.scrollUntilVisible(target, 120, scrollable: pageScroll());
    await tester.pumpAndSettle();
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('flutter_tts'), (_) async => 1);
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('flutter_tts'), null);
  });
  test('Datos y preferencias persisten; borrar perfil conserva accesibilidad y videos', () async {
    final s = await fresh();
    await s.prefs.setString('unrelated', 'keep');
    s.name = 'P01'; s.studied.add('rcp');
    s.attempts.add(Attempt('rcp', 3, 4, 50, DateTime(2026, 10, 21)));
    await s.updateAccessibility(scale: 1.6, contrast: true, rate: .85);
    await s.setVideo('rcp', 'https://example.com/video');
    final recovered = AppState(s.prefs); await recovered.load();
    expect(recovered.attempts.single.percentage, 75);
    expect(recovered.studied, {'rcp'});
    expect(recovered.textScale, 1.6); expect(recovered.highContrast, isTrue);
    expect(recovered.speechRate, .85);
    await recovered.clear();
    final empty = AppState(s.prefs); await empty.load();
    expect(empty.attempts, isEmpty); expect(empty.name, '');
    expect(empty.textScale, 1.6); expect(empty.highContrast, isTrue);
    expect(empty.videoUrls['rcp'], 'https://example.com/video');
    expect(s.prefs.getString('unrelated'), 'keep');
  });
  test('Personalización persiste y borrar perfil conserva los ajustes del dispositivo', () async {
    final s = await fresh();
    s.name = 'Dani'; s.avatar = 6; s.profileColor = 4;
    s.bio = 'Aprendo para ayudar'; s.learningGoal = learningGoals[1];
    s.preferredLesson = 'torcedura';
    await s.updateAccessibility(scale: 1.4);
    await s.setVideo('rcp', 'https://example.com/video');
    final loaded = AppState(s.prefs); await loaded.load();
    expect(loaded.avatar, 6); expect(loaded.profileColor, 4);
    expect(loaded.bio, 'Aprendo para ayudar'); expect(loaded.learningGoal, learningGoals[1]);
    expect(loaded.preferredLesson, 'torcedura');
    await loaded.clear();
    final cleared = AppState(s.prefs); await cleared.load();
    expect(cleared.bio, ''); expect(cleared.profileColor, 0);
    expect(cleared.learningGoal, learningGoals[0]); expect(cleared.preferredLesson, 'rcp');
    expect(cleared.textScale, 1.4); expect(cleared.videoUrls['rcp'], 'https://example.com/video');
  });
  testWidgets('Perfil previsualiza, descarta y guarda cambios sin perder resultados', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh(); s.name = 'P01';
    s.attempts.add(Attempt('rcp', 3, 4, 40, DateTime(2026, 10, 21)));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Profile(state: s))));
    final alias = find.byWidgetPredicate((w) => w is TextField && w.decoration?.labelText == 'Alias');
    await tester.scrollUntilVisible(alias, 180, scrollable: pageScroll());
    await tester.enterText(alias, 'Dani'); await tester.pumpAndSettle();
    expect(s.name, 'P01');
    await tapVisible(tester, find.text('Descartar cambios'));
    expect(tester.widget<TextField>(alias).controller!.text, 'P01');
    await tester.ensureVisible(alias);
    await tester.pumpAndSettle();
    await tester.enterText(alias, 'Dani'); await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Guardar cambios'));
    expect(s.name, 'Dani'); expect(s.attempts.single.percentage, 75);
    final loaded = AppState(s.prefs); await loaded.load();
    expect(loaded.name, 'Dani'); expect(loaded.attempts.length, 1);
    expect(tester.takeException(), isNull);
  });
  test('Progreso ordena intentos, calcula resultados y conserva compatibilidad', () async {
    final s = await fresh();
    final early = Attempt('rcp', 1, 4, 30, DateTime(2026, 10, 20));
    final late = Attempt('rcp', 3, 4, 50, DateTime(2026, 10, 21),
      review: ['Repasa cómo pedir ayuda'], eventCount: 8);
    final stats = ProgressStats([late, early]);
    expect(stats.average, 50); expect(stats.best, 75); expect(stats.seconds, 80);
    expect(stats.change, 50); expect(stats.latest, same(late));
    expect(ProgressStats([]).average, isNull); expect(ProgressStats([early]).change, isNull);
    final old = Attempt.fromJson({'lesson': 'rcp', 'correct': 1, 'total': 4,
      'seconds': 30, 'date': '2026-10-20T00:00:00.000'});
    expect(old.review, isNull); expect(old.eventCount, isNull);
    s.attempts.addAll([old, late]); await s.save();
    final loaded = AppState(s.prefs); await loaded.load();
    expect(loaded.attempts.first.review, isNull);
    expect(loaded.attempts.last.review, ['Repasa cómo pedir ayuda']);
    expect(loaded.attempts.last.eventCount, 8);
  });
  testWidgets('Progreso vacío con texto ampliado permite explorar módulos', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh(); var explored = false;
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(1.6)), child: child!),
      home: Scaffold(body: ProgressPage(state: s, onLearn: (_) {}, onPractice: (_) {},
        onExplore: () => explored = true))));
    await tapVisible(tester, find.text('Explorar módulos'));
    expect(explored, isTrue);
    expect(find.text('Evolución de resultados'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Filtro de progreso muestra solo sus intentos y abre el repaso guardado', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh();
    s.attempts.add(Attempt('rcp', 3, 4, 40, DateTime(2026, 10, 21), review: ['Repasa cómo pedir ayuda'], eventCount: 5));
    s.attempts.add(Attempt('torcedura', 4, 4, 60, DateTime(2026, 10, 22)));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ProgressPage(state: s,
      onLearn: (_) {}, onPractice: (_) {}, onExplore: () {}))));
    await tapVisible(tester, find.byKey(const ValueKey('progress-filter-rcp')));
    await tapVisible(tester, find.byKey(const ValueKey('progress-attempt-0')));
    expect(find.text('Detalle · RCP'), findsOneWidget);
    expect(find.text('• Repasa cómo pedir ayuda'), findsOneWidget);
    expect(find.byKey(const ValueKey('progress-attempt-1')), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Accesibilidad aplica cambios y restablece sin borrar la voz ni el perfil', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh(); s.name = 'Dani';
    s.ttsVoice = {'name': 'Voz de prueba', 'locale': 'es-MX'};
    await tester.pumpWidget(AuxilioApp(state: s));
    await tapVisible(tester, find.text('Texto y accesibilidad'));
    await tester.pump(const Duration(milliseconds: 700)); await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const ValueKey('text-size-1.6')));
    expect(s.textScale, 1.6);
    await tapVisible(tester, find.byType(SwitchListTile));
    expect(s.highContrast, isTrue);
    await tapVisible(tester, find.byKey(const ValueKey('speech-rate-0.85')));
    expect(s.speechRate, .85);
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('Restablecer ajustes'));
    expect(s.textScale, 1); expect(s.highContrast, isFalse); expect(s.speechRate, 1);
    expect(s.ttsVoice, {'name': 'Voz de prueba', 'locale': 'es-MX'});
    expect(s.name, 'Dani');
    final loaded = AppState(s.prefs); await loaded.load();
    expect(loaded.textScale, 1); expect(loaded.highContrast, isFalse);
    expect(loaded.ttsVoice?['name'], 'Voz de prueba');
    expect(tester.takeException(), isNull);
  });
  testWidgets('Aprender guarda el paso y retoma sin marcar el módulo completo', (tester) async {
    final s = await fresh(); final lesson = lessons.first;
    await tester.pumpWidget(MaterialApp(home: LessonPage(key: const ValueKey('first-open'), state: s, lesson: lesson)));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Siguiente paso'));
    expect(s.lessonPositions['rcp'], 1); expect(s.lessonSteps['rcp'], 1);
    expect(s.studied, isEmpty);
    final loaded = AppState(s.prefs); await loaded.load();
    await tester.pumpWidget(MaterialApp(home: LessonPage(key: const ValueKey('reopen'), state: loaded, lesson: lesson)));
    await tester.pumpAndSettle();
    expect(find.text('RCP · Paso 2 de 4'), findsOneWidget);
    await tapVisible(tester, find.text('Paso anterior'));
    expect(loaded.lessonPositions['rcp'], 0); expect(loaded.lessonSteps['rcp'], 1);
    expect(loaded.studied, isEmpty);
    await loaded.clear();
    expect(loaded.lessonSteps, isEmpty); expect(loaded.lessonPositions, isEmpty);
  });
  test('La biblioteca reconoce módulos anteriores y propone el siguiente pendiente', () async {
    final s = await fresh(); s.preferredLesson = 'rcp';
    expect(lessonAction(s, lessons.first), 'Comenzar');
    s.studied.add('rcp');
    expect(reviewedSteps(s, lessons.first), 4);
    expect(lessonAction(s, lessons.first), 'Repasar módulo');
    expect(suggestedLesson(s).id, 'torcedura');
  });
  testWidgets('Alternar Inicio y Aprender conserva el temario sin confundirlo con el scroll', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh(); s.name = 'P01';
    await tester.pumpWidget(AuxilioApp(state: s));
    await tapVisible(tester, find.text('Probar sin cuenta'));
    Finder nav(String label) => find.descendant(of: find.byType(NavigationBar), matching: find.text(label));
    await tester.tap(nav('Aprender')); await tester.pumpAndSettle();
    final outline = find.byKey(const PageStorageKey('library-outline-rcp'));
    await tester.scrollUntilVisible(outline, 180, scrollable: pageScroll());
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.tap(nav('Inicio')); await tester.pumpAndSettle();
      await tester.tap(nav('Aprender')); await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(outline, findsOneWidget);
    }
    final title = find.descendant(of: outline, matching: find.text('Qué vas a aprender'));
    await tapVisible(tester, title);
    expect(find.descendant(of: outline, matching: find.text('1. ${lessons.first.blocks.first.$1}')).hitTestable(), findsOneWidget);
    await tester.tap(nav('Inicio')); await tester.pumpAndSettle();
    await tester.tap(nav('Aprender')); await tester.pumpAndSettle();
    await tester.ensureVisible(outline); await tester.pumpAndSettle();
    expect(find.descendant(of: outline, matching: find.text('1. ${lessons.first.blocks.first.$1}')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('Audio mantiene velocidad normal web y normaliza siglas y rangos', () {
    expect(engineSpeechRate(1, web: true), 1);
    expect(engineSpeechRate(1, web: false), .5);
    expect(narrationText('RCP, DEA y 100–120'),
      'reanimación cardiopulmonar, desfibrilador externo automático y de 100 a 120');
    final voices = spanishVoices([
      {'name': 'English', 'locale': 'en-US'},
      {'name': 'Voz básica', 'locale': 'es-ES'},
      {'name': 'Voz natural', 'locale': 'es-MX'},
    ]);
    expect(voices.length, 2);
    expect(voices.first['locale'], 'es-MX');
  });
  test('Cada paso tiene una ilustración incluida en los recursos', () async {
    for (final lesson in lessons) {
      final visuals = lessonIllustrations[lesson.id]!;
      expect(visuals.length, lesson.blocks.length);
      for (final visual in visuals) {
        final bytes = await rootBundle.load(visual.path);
        expect(bytes.lengthInBytes, greaterThan(100));
        expect(visual.description, isNotEmpty);
      }
    }
  });
  test('Los enlaces aceptan HTTPS y rechazan esquemas inseguros y credenciales', () {
    expect(isSecureVideoUrl('https://example.com/video'), isTrue);
    for (final input in ['http://example.com', 'javascript:alert(1)', 'archivo',
      'https://', 'https://user:secret@example.com']) {
      expect(isSecureVideoUrl(input), isFalse);
    }
  });
  testWidgets('Menú con dos módulos y texto ampliado en pantalla móvil', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh(); s.name = 'Participante'; s.textScale = 1.6;
    await tester.pumpWidget(AuxilioApp(state: s));
    await tapVisible(tester, find.text('Probar sin cuenta'));
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Aprender')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('RCP'), 200, scrollable: pageScroll());
    expect(find.text('RCP'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Torceduras'), 200, scrollable: pageScroll());
    expect(find.text('Torceduras'), findsOneWidget);
    expect(find.text('Quemaduras'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Inicio amplio mantiene accesibles ambos módulos y su navegación', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final s = await fresh(); s.name = 'Participante';
    await tester.pumpWidget(AuxilioApp(state: s));
    await tapVisible(tester, find.text('Probar sin cuenta'));
    expect(find.byType(LearningLibrary), findsNothing);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Aprender')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Torceduras'), 160, scrollable: pageScroll());
    await tester.pumpAndSettle();
    final rcp = tester.getTopLeft(find.text('RCP'));
    final ankle = tester.getTopLeft(find.text('Torceduras'));
    expect((rcp.dy - ankle.dy).abs(), lessThan(2));
    expect(ankle.dx, greaterThan(rcp.dx));
    expect(tester.takeException(), isNull);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Aprender')));
    await tester.pumpAndSettle();
    expect(find.byType(LearningLibrary), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('La lectura solo se marca revisada al completar todos los pasos', (tester) async {
    final s = await fresh();
    await tester.pumpWidget(MaterialApp(home: LessonPage(state: s, lesson: lessons.first)));
    expect(s.studied, isEmpty);
    for (var i = 0; i < lessons.first.blocks.length - 1; i++) {
      final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
      expect(bar.value, (i + 1) / lessons.first.blocks.length);
      expect(bar.semanticsValue, isNull); // Flutter genera un porcentaje numérico.
      expect(tester.takeException(), isNull);
      await tapVisible(tester, find.text('Siguiente paso'));
      expect(s.studied, isEmpty);
    }
    await tapVisible(tester, find.text('Pasar a la práctica'));
    expect(s.studied, {'rcp'});
    expect(find.text('Prepara tu práctica'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Una pregunta se puntúa una vez y el resultado se guarda', (tester) async {
    final s = await fresh(); final lesson = lessons.first;
    await tester.pumpWidget(MaterialApp(home: Quiz(state: s, lesson: lesson, practiceSeconds: 10, eventCount: 4)));
    for (var i = 0; i < lesson.questions.length; i++) {
      final q = lesson.questions[i];
      await tapVisible(tester, find.text(q.options[q.correct]));
      await tapVisible(tester, find.text('Comprobar respuesta'));
      expect(find.text('Comprobar respuesta'), findsNothing);
      final next = find.text(i == lesson.questions.length - 1 ? 'Ver resultados' : 'Siguiente pregunta');
      await tapVisible(tester, next);
    }
    expect(s.attempts.length, 1); expect(s.attempts.single.percentage, 100);
    expect(find.text('100%'), findsOneWidget);
  });
}
