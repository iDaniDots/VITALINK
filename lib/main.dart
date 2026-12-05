import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'content.dart';
import 'state.dart';
import 'learning.dart';
import 'settings.dart';
import 'visual.dart';
import 'progress.dart';
import 'library_page.dart';
import 'auth_pages.dart';
import 'experience.dart';
import 'device_page.dart';
import 'practice_guide.dart';
import 'ble_link.dart' show SensorReading;

final routeObserver = RouteObserver<ModalRoute<dynamic>>();

const brand = 'VITALINK';
const red = Color(0xFF167D8D);
const blue = Color(0xFF167D8D);
const ink = Color(0xFF102F46);
const avatars = [Icons.person_outline, Icons.face_outlined, Icons.school_outlined,
  Icons.favorite_outline];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(await SharedPreferences.getInstance());
  await state.load();
  await state.accounts.initialize();
  await state.restoreSession();
  runApp(AuxilioApp(state: state));
}

class AuxilioApp extends StatelessWidget {
  const AuxilioApp({super.key, required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: state, builder: (context, _) => MaterialApp(
    debugShowCheckedModeBanner: false,
    navigatorObservers: [routeObserver],
    title: brand,
    theme: vitalinkTheme(state.highContrast),
    builder: (context, child) {
      final media = MediaQuery.of(context);
      return MediaQuery(data: media.copyWith(
        textScaler: TextScaler.linear(media.textScaler.scale(1) * state.textScale),
        highContrast: media.highContrast || state.highContrast), child: child!);
    },
    home: state.signedIn ? Home(state: state) : Welcome(state: state),
  ));
}

void push(BuildContext context, Widget page) => Navigator.of(context).push(
  MaterialPageRoute<void>(builder: (_) => page));

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.controller});
  final List<Widget> children;
  final ScrollController? controller;
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.topCenter,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 760),
      child: ListView(controller: controller, padding: const EdgeInsets.all(24), children: children)));
}

class Note extends StatelessWidget {
  const Note(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 12), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: const Color(0xFFE6F1ED),
      borderRadius: BorderRadius.circular(14)),
    child: Text(text, style: const TextStyle(fontSize: 13, height: 1.45)));
}

class Heading extends StatelessWidget {
  const Heading(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.only(top: 14, bottom: 12),
    child: Text(text, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold, color: ink)));
}

class Welcome extends StatelessWidget {
  const Welcome({super.key, required this.state});
  final AppState state;
  @override
  Widget build(BuildContext context) => Scaffold(body: SafeArea(child: Align(
    alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1000),
      child: ListView(padding: const EdgeInsets.all(24), children: [
        Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16, runSpacing: 12, children: [const AppBrand(large: true),
          TextButton.icon(onPressed: () => push(context, AccessibilityPage(state: state)),
            icon: const Icon(Icons.accessibility_new), label: const Text('Texto y accesibilidad'))]),
        const SizedBox(height: 28), const LearningHero(name: '', welcome: true),
        const SizedBox(height: 28),
        Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Heading('¡Bienvenido!'), const Text('Elige cómo quieres comenzar tu aprendizaje.'),
            const SizedBox(height: 20),
            FilledButton(onPressed: () => push(context, Access(state: state, register: false)),
              child: const Text('Iniciar sesión')),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: () => push(context, Access(state: state, register: true)),
              child: const Text('Registrarse')),
            TextButton(onPressed: () async {
              await state.enterGuest();
              if (!context.mounted) return;
              Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => Home(state: state)));
            }, child: const Text('Probar sin cuenta')),
            const Note('Puedes crear una cuenta o explorar como invitado. Tu progreso se guarda en este dispositivo.'),
            const Text('Practica solo con el muñeco. La app no sustituye un curso con instructor ni la atención de emergencia.',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.5)),
          ]))),
        const SizedBox(height: 24),
      ])))));
}

class Home extends StatefulWidget {
  const Home({super.key, required this.state});
  final AppState state;
  @override
  State<Home> createState() => _HomeState();
}
class _HomeState extends State<Home> {
  int tab = 0;
  late bool setupVisible;
  @override
  void initState() {
    super.initState();
    setupVisible = widget.state.signedIn && !widget.state.onboardingComplete;
  }
  Widget continuation(BuildContext context) {
    final lesson = suggestedLesson(widget.state);
    final complete = widget.state.studied.contains(lesson.id);
    final reviewed = reviewedSteps(widget.state, lesson);
    final action = lessonAction(widget.state, lesson);
    return Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Tag('TU SIGUIENTE PASO', icon: Icons.route_outlined), const SizedBox(height: 18),
        Text(complete ? 'Sigue practicando ${lesson.name}' : 'Continúa con ${lesson.name}',
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: navy)),
        const SizedBox(height: 10), Text(complete ? 'Ya revisaste los módulos. Refuerza lo aprendido con una práctica.' :
          '$reviewed de ${lesson.blocks.length} pasos revisados. Puedes avanzar a tu ritmo.'),
        const SizedBox(height: 18),
        FilledButton.icon(key: const ValueKey('home-continue'),
          onPressed: () => complete ? push(context, Preparation(state: widget.state, lesson: lesson)) :
            push(context, LessonPage(state: widget.state, lesson: lesson)),
          icon: Icon(complete ? Icons.play_arrow : Icons.arrow_forward),
          label: Text(complete ? 'Practicar' : action == 'Comenzar' ? 'Comenzar a aprender' : 'Continuar aprendiendo')),
        const SizedBox(height: 10),
        OutlinedButton(onPressed: () => setState(() => tab = 1), child: const Text('Explorar módulos')),
      ])));
  }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: widget.state, builder: (context, _) => Scaffold(
    appBar: AppBar(title: const AppBrand(), actions: [
      IconButton(tooltip: 'Texto y accesibilidad', icon: const Icon(Icons.text_fields),
        onPressed: () => push(context, AccessibilityPage(state: widget.state))),
      IconButton(tooltip: 'Mi perfil', onPressed: () => setState(() { setupVisible = false; tab = 3; }),
        icon: ProfileAvatar(state: widget.state, radius: 17)),
      const SizedBox(width: 12)]),
    bottomNavigationBar: Container(decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFDFE8E5)))),
      child: SafeArea(top: false, child: Align(heightFactor: 1, child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760), child: NavigationBar(
          selectedIndex: tab, onDestinationSelected: (i) => setState(() { setupVisible = false; tab = i; }),
          destinations: const [NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Inicio'),
            NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book_rounded), label: 'Aprender'),
            NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart_rounded), label: 'Progreso'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person_rounded), label: 'Perfil')]))))),
    body: setupVisible ? WelcomeSetup(state: widget.state, onDone: () => setState(() { setupVisible = false; tab = 0; })) : tab == 3 ? Profile(state: widget.state) : tab == 1 ? LearningLibrary(
      state: widget.state, onOpen: (lesson) => push(context, LessonPage(state: widget.state, lesson: lesson)),
      onPractice: (lesson) => push(context, Preparation(state: widget.state, lesson: lesson)),
      onGlossary: () => push(context, const GlossaryPage())) : tab == 2 ? ProgressPage(
      state: widget.state, onExplore: () => setState(() => tab = 1),
      onLearn: (lesson) => push(context, LessonPage(state: widget.state, lesson: lesson)),
      onPractice: (lesson) => push(context, Preparation(state: widget.state, lesson: lesson))) : Align(alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: ListView(
        padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 18 : 30), children: [
        if (widget.state.storageError != null) Note(widget.state.storageError!),
        if (tab == 0) ...[
          LearningHero(name: greetingName(widget.state.name)),
          if (widget.state.learningGoal != learningGoals[0]) ...[
            const SizedBox(height: 12), Tag('Tu meta: ${widget.state.learningGoal}', icon: Icons.flag_outlined)], const SizedBox(height: 20),
          continuation(context),
          const SizedBox(height: 12),
          CompanionCard(state: widget.state, compact: true,
            message: widget.state.attempts.isEmpty ? 'Una idea a la vez. Empieza con tu siguiente paso.' :
              'Sigue a tu ritmo. Puedes practicar o repasar tus respuestas.',
            action: 'Personalizar bienvenida', onAction: () => setState(() => setupVisible = true)),
          DeviceStatusPanel(compact: true, link: widget.state.ble),
        ],
        if (tab == 0) ...[
          const SizedBox(height: 8),
          ProgressSummary(studied: widget.state.studied.length, attempts: widget.state.attempts.length,
            open: () => setState(() => tab = 2)),
          Card(child: ListTile(leading: const CircleAvatar(backgroundColor: mint,
            child: Icon(Icons.translate, color: sea)), title: const Text('Glosario de términos'),
            subtitle: const Text('Resuelve tus dudas, palabra por palabra'),
            trailing: const Icon(Icons.arrow_forward_rounded), onTap: () => push(context, const GlossaryPage()))),
        ],
        const SizedBox(height: 20),
      ])))));
}

class Preparation extends StatelessWidget {
  const Preparation({super.key, required this.state, required this.lesson});
  final AppState state;
  final Lesson lesson;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text('Preparación: ${lesson.name}')),
    body: PageBody(children: [
      const Heading('Prepara tu práctica'),
      DeviceStatusPanel(link: state.ble),
      CompanionCard(state: state, message: 'Revisa tu espacio, prepara el muñeco y avanza un paso a la vez.'),
      if (lesson.id == 'torcedura') const AnkleFocus() else const Doll(),
      Text(lesson.id == 'rcp' ? 'Coloca el sensor de presión 1 en el pecho del muñeco para contar tus pulsaciones.' :
        'Prepara tu muñeco y la venda. Si lo tienes encendido, puedes conectarlo desde aquí.'),
      const Note('Conecta tu muñeco para practicar con él, o explora primero con los botones.'),
      const Text('1. Revisa el contenido del módulo.\n2. Coloca el muñeco sobre una base estable.\n3. Sigue la actividad sin practicar sobre personas.\n4. Contesta las preguntas al terminar.'),
      const SizedBox(height: 24),
      ...[
        AnimatedBuilder(animation: state.ble, builder: (context, _) {
          final ready = state.ble.fresh && state.ble.reading?.test == false;
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FilledButton(key: const ValueKey('start-doll-practice'), onPressed: ready ? () =>
              push(context, Practice(state: state, lesson: lesson, withDoll: true)) : null,
              child: const Text('Practicar con mi muñeco')),
            const SizedBox(height: 10),
            Text(ready ? 'Tu muñeco está respondiendo. Ya puedes comenzar.' :
              state.ble.fresh && state.ble.reading?.test == true ? 'Estás probando la conexión. Para practicar con el muñeco, tu equipo debe activar sus respuestas reales.' :
              'Conecta tu muñeco y espera su respuesta para comenzar.'),
          ]);
        }),
        const SizedBox(height: 16),
      ],
      OutlinedButton(onPressed: () => push(context, Practice(state: state, lesson: lesson)), child: const Text('Explorar con botones')),
    ]));
}

class Doll extends StatelessWidget {
  const Doll({super.key, this.image = 'rcp_3'});
  final String image;
  @override
  Widget build(BuildContext context) => Card(clipBehavior: Clip.antiAlias, child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(height: 220, child: Image.asset('assets/illustrations/$image.png', fit: BoxFit.cover,
        semanticLabel: 'Muñeco de trapo para práctica académica',
        errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.accessibility_new_rounded, size: 80, color: sea)))),
      const Padding(padding: EdgeInsets.all(16), child: Tag('Muñeco de trapo · práctica demo', icon: Icons.science_outlined)),
    ]));
}

class Practice extends StatefulWidget {
  const Practice({super.key, required this.state, required this.lesson, this.withDoll = false});
  final AppState state;
  final Lesson lesson;
  final bool withDoll;
  @override
  State<Practice> createState() => _PracticeState();
}
class _PracticeState extends State<Practice> {
  final clock = Stopwatch();
  Timer? timer;
  final events = <int>[];
  bool excessive = false;
  int movements = 0;
  int guidedStep = 0;
  SensorReading? rcpRest;
  int? get pressureRest => rcpRest?.force1;
  DateTime? lastPressureSample;
  bool pressurePressed = false;
  bool pressureArmed = false;

  bool get readsRcpPressure => isRcp && widget.withDoll;

  void readRcpPressure() {
    final link = widget.state.ble;
    if (!dollReady) {
      clock.stop();
      rcpRest = null;
      pressurePressed = false;
      pressureArmed = false;
      lastPressureSample = null;
      if (mounted) setState(() {});
      return;
    }
    final rest = pressureRest;
    final time = link.receivedAt!;
    if (rest == null || time == lastPressureSample) return;
    if (lastPressureSample != null &&
        time.difference(lastPressureSample!) > const Duration(milliseconds: 600)) {
      pressurePressed = false;
      pressureArmed = false;
    }
    lastPressureSample = time;
    final delta = link.reading!.force1 - rest;
    if (delta <= 60) {
      pressureArmed = true;
      if (pressurePressed) {
        pressurePressed = false;
        setState(() => events.add(clock.elapsedMilliseconds));
      }
    } else if (delta >= 120 && pressureArmed && !pressurePressed) {
      pressurePressed = true;
      clock.start();
    }
  }

  void calibratePressure() {
    if (!dollReady) return;
    setState(() {
      rcpRest = widget.state.ble.reading!;
      lastPressureSample = widget.state.ble.receivedAt;
      pressurePressed = false;
      pressureArmed = true;
    });
  }
  final completedSteps = <int>{};
  final guideScroll = ScrollController();
  bool get dollReady => widget.state.ble.fresh && widget.state.ble.reading?.test == false;
  bool get isRcp => widget.lesson.id == 'rcp';
  String get elapsedRcp {
    final seconds = clock.elapsed.inSeconds;
    final minutesText = (seconds ~/ 60).toString().padLeft(2, '0');
    final secondsText = (seconds % 60).toString().padLeft(2, '0');
    return '$minutesText:$secondsText';
  }
  void moveGuide(int step) {
    setState(() => guidedStep = step);
    if (guideScroll.hasClients) guideScroll.animateTo(0, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
  }
  double? get rate {
    if (events.length < 3 || clock.elapsedMilliseconds - events.last > 3000) return null;
    final recent = events.length > 8 ? events.sublist(events.length - 8) : events;
    final span = recent.last - recent.first;
    return span <= 0 ? null : (recent.length - 1) * 60000 / span;
  }
  @override
  void initState() { super.initState();
    if (!isRcp && (!widget.withDoll || dollReady)) clock.start();
    if (readsRcpPressure) widget.state.ble.addListener(readRcpPressure);
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.withDoll && !isRcp) { if (dollReady) { clock.start(); } else { clock.stop(); } }
      if (mounted) setState(() {});
    });
  }
  @override
  void dispose() {
    if (readsRcpPressure) widget.state.ble.removeListener(readRcpPressure);
    timer?.cancel(); clock.stop(); guideScroll.dispose(); super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text('Práctica: ${widget.lesson.name}')),
    body: PageBody(controller: guideScroll, children: [
      Note(widget.lesson.id == 'rcp'
        ? 'Ensayo de RCP solo con manos para adultos. Practica en un maniquí adecuado y con supervisión; nunca sobre una persona sana.'
        : 'Practica solo con el muñeco. Una lesión real puede necesitar valoración antes de vendarla.'),
      PracticeGuide(lessonId: widget.lesson.id, index: guidedStep, reviewed: completedSteps,
        withDoll: widget.withDoll, canMark: !widget.withDoll || dollReady,
        onMark: () => setState(() => completedSteps.add(guidedStep)), onMove: moveGuide),
      if (isRcp) Card(child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Heading(readsRcpPressure ? 'RCP con tu muñeco' : 'Simulación de RCP'),
          Text(readsRcpPressure
            ? 'El cronómetro arranca al presionar. Cada pulsación se suma al soltar el sensor del pecho.'
            : 'El cronómetro empieza con tu primera pulsación.'),
          const SizedBox(height: 12),
          Wrap(spacing: 28, runSpacing: 12, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Pulsaciones'),
              Text('${events.length}', style: Theme.of(context).textTheme.headlineMedium),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Tiempo transcurrido'),
              Text(elapsedRcp, style: Theme.of(context).textTheme.headlineMedium),
            ]),
          ]),
          const SizedBox(height: 12),
          if (readsRcpPressure) ...[
            if (pressureRest == null) const Text('Deja el sensor del pecho sin presionar y ajusta el punto de reposo.'),
            OutlinedButton(onPressed: dollReady ? calibratePressure : null,
              child: Text(pressureRest == null ? 'Ajustar sensor en reposo' : 'Volver a ajustar sensor')),
          ] else FilledButton.icon(onPressed: () => setState(() {
            clock.start();
            events.add(clock.elapsedMilliseconds);
          }), icon: const Icon(Icons.touch_app), label: const Text('Simular pulsación')),
          const SizedBox(height: 8),
          Text(rate == null ? 'Haz al menos 3 pulsaciones seguidas para ver el ritmo.' :
            'Ritmo reciente: ${rate!.round()} pulsaciones por minuto'),
          if (rate != null) Note(rate! >= 100 && rate! <= 120
            ? 'Tu ritmo de pulsaciones está en el intervalo de referencia.'
            : 'Tu ritmo está fuera del intervalo de referencia de 100–120 por minuto.'),
          Text(readsRcpPressure ? 'El sensor registra pulsaciones del muñeco. No mide la profundidad ni evalúa la técnica.' :
            'Las pulsaciones son simuladas. No se evalúa la técnica física.'),
          if (readsRcpPressure) AnimatedBuilder(
            animation: widget.state.ble,
            builder: (context, _) => dollReady ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 14),
                const Divider(),
                const SizedBox(height: 8),
                SensorReadings.rcp(link: widget.state.ble, rcpRest: rcpRest),
              ],
            ) : const SizedBox.shrink(),
          ),
        ]),
      )),
      if (widget.lesson.id == 'torcedura') const AnkleFocus() else const Doll(),
      if (!isRcp || widget.withDoll) DeviceStatusPanel(link: widget.state.ble),
      if (widget.withDoll && !isRcp) AnimatedBuilder(animation: widget.state.ble,
        builder: (context, _) => SensorReadings(link: widget.state.ble)),
      if (widget.withDoll && !dollReady) const Note('Pausamos la práctica mientras tu muñeco vuelve a responder. Revisa que siga encendido y cerca.'),
      if (!widget.withDoll && !isRcp) ...[
      const Heading('Simulación con botones'),
      const Text('Puedes explorar con estos botones. Sus cambios son de ejemplo y se cuentan por separado.'),
        const Text('Simula el estado del sensor mientras practicas cómo proteger el tobillo del muñeco. No gires la articulación para intentar acomodarla.'),
        Heading(excessive ? 'Cambio de flexión detectado' : 'Posición estable simulada'),
        FilledButton(onPressed: () => setState(() { excessive = true; movements++; }),
          child: const Text('Simular movimiento del tobillo')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: () => setState(() => excessive = false), child: const Text('Simular posición estable')),
        const Note('Un estado estable no demuestra que la venda ni la atención sean correctas. La revisión física corresponde al instructor.'),
      ],
      if (!isRcp) _AnklePracticeProgress(
        reviewed: completedSteps, onReview: moveGuide),
      const SizedBox(height: 20),
      OutlinedButton(onPressed: () => setState(() { events.clear(); excessive = false; movements = 0; guidedStep = 0; completedSteps.clear(); if (isRcp) clock.stop(); clock.reset(); rcpRest = null; pressurePressed = false; pressureArmed = false; lastPressureSample = null; }),
        child: const Text('Reiniciar práctica')),
      const SizedBox(height: 12),
      FilledButton(onPressed: widget.withDoll && !dollReady ? null : () {
        if (widget.withDoll && !dollReady) return;
        clock.stop(); timer?.cancel();
        Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => Quiz(state: widget.state,
          lesson: widget.lesson, physicalPractice: widget.withDoll, practiceSeconds: clock.elapsed.inSeconds, practiceSteps: completedSteps.length,
          eventCount: widget.lesson.id == 'rcp' ? events.length : movements)));
      }, child: const Text('Terminar y evaluar conocimientos')),
    ]));
}

class _AnklePracticeProgress extends StatelessWidget {
  const _AnklePracticeProgress({required this.reviewed, required this.onReview});
  final Set<int> reviewed;
  final ValueChanged<int> onReview;

  @override
  Widget build(BuildContext context) {
    final total = anklePractice.length;
    final next = List<int>.generate(total, (index) => index)
      .indexWhere((index) => !reviewed.contains(index));
    return Card(child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Heading('Avance de la práctica'),
        Text('${reviewed.length} de $total pasos revisados'),
        const SizedBox(height: 8),
        LinearProgressIndicator(value: reviewed.length / total,
          minHeight: 8, borderRadius: BorderRadius.circular(8),
          semanticsLabel: 'Avance de la práctica'),
        const SizedBox(height: 12),
        if (next >= 0) ...[
          Text('Por revisar: ${anklePractice[next].title}'),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => onReview(next),
            child: const Text('Ir al paso pendiente')),
        ] else const Text('Revisaste todos los pasos. Ya puedes pasar a la evaluación.'),
      ]),
    ));
  }
}

class Quiz extends StatefulWidget {
  const Quiz({super.key, required this.state, required this.lesson,
    required this.practiceSeconds, required this.eventCount, this.questionIndices, this.practiceSteps, this.physicalPractice = false});
  final AppState state;
  final Lesson lesson;
  final int practiceSeconds, eventCount;
  final List<int>? questionIndices;
  final int? practiceSteps;
  final bool physicalPractice;
  @override
  State<Quiz> createState() => _QuizState();
}
class _QuizState extends State<Quiz> {
  final scroll = ScrollController();
  int index = 0, correct = 0;
  int? selection;
  bool checked = false, saving = false;
  final clock = Stopwatch()..start();
  final review = <String>[];
  final missed = <int>[];
  List<int> get questionIndices {
    final valid = widget.questionIndices?.where((i) => i >= 0 && i < widget.lesson.questions.length).toSet().toList();
    return valid == null || valid.isEmpty ? List.generate(widget.lesson.questions.length, (i) => i) : valid;
  }
  List<Question> get questions => questionIndices.map((i) => widget.lesson.questions[i]).toList();
  @override
  void dispose() { scroll.dispose(); clock.stop(); super.dispose(); }
  Future<void> next() async {
    if (index + 1 < questions.length) {
      if (scroll.hasClients) scroll.jumpTo(0);
      setState(() { index++; selection = null; checked = false; }); return;
    }
    setState(() => saving = true);
    clock.stop();
    final attempt = Attempt(widget.lesson.id, correct, questions.length,
      widget.practiceSeconds + clock.elapsed.inSeconds, DateTime.now(),
      review: List<String>.of(review), eventCount: widget.eventCount,
      missedQuestions: List<int>.of(missed), reviewOnly: widget.questionIndices != null, practiceSteps: widget.practiceSteps, physicalPractice: widget.physicalPractice);
    widget.state.attempts.add(attempt);
    await widget.state.save();
    if (!mounted) { return; }
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => Results(
      state: widget.state, lesson: widget.lesson, attempt: attempt, review: review, events: widget.eventCount,
      error: widget.state.storageError)));
  }
  @override
  Widget build(BuildContext context) {
    final q = questions[index];
    return Scaffold(appBar: AppBar(title: const Text('Evaluación')),
      body: PageBody(controller: scroll, children: [
        Text('${widget.questionIndices == null ? 'Pregunta' : 'Repaso dirigido · Pregunta'} ${index + 1} de ${questions.length}'),
        CompanionCard(state: widget.state, message: checked ?
          (selection == q.correct ? 'Bien pensado. Lee la explicación para reforzar tu decisión.' : 'Podemos aprender de esta respuesta. Revisa la explicación antes de avanzar.') :
          'Lee la situación y elige una opción. Puedes cambiarla antes de comprobar.'),
        const SizedBox(height: 12), LinearProgressIndicator(value: (index + 1) / questions.length),
        Heading(q.prompt),
        for (int i = 0; i < q.options.length; i++) Padding(padding: const EdgeInsets.only(bottom: 12),
          child: OutlinedButton(style: OutlinedButton.styleFrom(alignment: Alignment.centerLeft,
            padding: const EdgeInsets.all(18),
            backgroundColor: selection == i ? const Color(0xFFDCF0E9) : Colors.white,
            side: BorderSide(color: selection == i ? blue : const Color(0xFFD0D9E2))),
            onPressed: checked ? null : () => setState(() => selection = i),
            child: Semantics(selected: selection == i, child: Text(
              '${selection == i ? '✓ Seleccionada: ' : ''}${q.options[i]}',
              style: const TextStyle(color: ink))))),
        if (checked) ...[
          Heading(selection == q.correct ? '¡Correcto!' : 'Revisemos esta decisión'),
          Semantics(liveRegion: true, child: Note(q.explanation)),
          FilledButton(onPressed: saving ? null : next,
            child: Text(saving ? 'Guardando…' : index + 1 == questions.length ? 'Ver resultados' : 'Siguiente pregunta')),
        ] else FilledButton(onPressed: selection == null ? null : () => setState(() {
          checked = true;
          if (selection == q.correct) { correct++; } else { review.add(q.explanation); missed.add(questionIndices[index]); }
        }), child: const Text('Comprobar respuesta')),
      ]));
  }
}

class Results extends StatelessWidget {
  const Results({super.key, required this.lesson, required this.attempt,
    required this.review, required this.events, this.error, this.state});
  final Lesson lesson;
  final Attempt attempt;
  final List<String> review;
  final int events;
  final String? error;
  final AppState? state;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Resultados')),
    body: PageBody(children: [
      const Center(child: Icon(Icons.emoji_events_outlined, size: 84, color: Color(0xFFE1A11A))),
      Heading(attempt.reviewOnly ? '¡Terminaste tu repaso!' : '¡Terminaste tu práctica!'),
      if (state != null) CompanionCard(state: state!, message: review.isEmpty ?
        'Respondiste correctamente. Puedes seguir repasando para afianzar lo aprendido.' :
        'Cada intento nos deja algo nuevo. Repasemos las decisiones que necesitan más atención.'),
      if (attempt.reviewOnly) const Tag('Repaso dirigido', icon: Icons.replay_outlined),
      Center(child: Text('${attempt.percentage}%', style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: blue))),
      Center(child: Text('${attempt.correct} de ${attempt.total} respuestas correctas')),
      Note(attempt.reviewOnly ? '${attempt.seconds} s de repaso dirigido. El resultado corresponde solo a las preguntas repasadas.' : attempt.physicalPractice && lesson.id == 'rcp' ? '$events pulsaciones detectadas con tu muñeco. La calificación mide conocimientos, no técnica física.' : attempt.physicalPractice ? 'Practicaste con tu muñeco conectado. Este resultado corresponde a tus respuestas; la colocación de la venda se revisa con tu instructor.' : '$events eventos manuales simulados · ${attempt.seconds} s en práctica y evaluación. La calificación mide conocimientos, no técnica física.'),
      if (error != null) Note(error!),
      if (attempt.practiceSteps != null) Note('${attempt.practiceSteps} pasos de práctica marcados como revisados por ti. No representan una evaluación física.'),
      if (attempt.missedQuestions != null && !attempt.reviewOnly) ...[
        const Heading('Lo que respondiste bien'),
        if (attempt.correct == 0) const Text('En el próximo intento podrás revisar estas decisiones con calma.'),
        for (int i = 0; i < lesson.questions.length; i++)
          if (!attempt.missedQuestions!.contains(i)) ListTile(contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle_outline, color: sea), title: Text(lesson.questions[i].prompt)),
      ],
      Heading(review.isEmpty ? 'Buen trabajo' : 'Para reforzar'),
      if (review.isEmpty) const Text('Repite los escenarios y revisa el contenido con tu instructor.'),
      for (final item in review) Note(item),
      const SizedBox(height: 16),
      if (state != null) ...[
        if (attempt.missedQuestions?.isNotEmpty ?? false) FilledButton(onPressed: () =>
          Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => Quiz(
            state: state!, lesson: lesson, practiceSeconds: 0, eventCount: 0,
            questionIndices: attempt.missedQuestions!))), child: const Text('Repasar mis errores')),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
          builder: (_) => Practice(state: state!, lesson: lesson, withDoll: attempt.physicalPractice))), child: const Text('Repetir práctica')),
        const SizedBox(height: 16),
        OutlinedButton(onPressed: () => push(context, LessonPage(state: state!, lesson: lesson)), child: const Text('Revisar pasos del módulo')),
        const SizedBox(height: 24),
      ],
      FilledButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: const Text('Volver al menú principal')),
      const SizedBox(height: 12),
      TextButton(onPressed: () => push(context, Sources()), child: const Text('Consultar fuentes')),
      const SizedBox(height: 24),
    ]));
}

class Profile extends StatefulWidget {
  const Profile({super.key, required this.state});
  final AppState state;
  @override
  State<Profile> createState() => _ProfileState();
}
class _ProfileState extends State<Profile> {
  late final TextEditingController name, bio;
  late int avatar, color, background, companion;
  late bool googlePhoto;
  late String goal, preferred;
  bool dirty = false, saving = false;
  @override
  void initState() {
    super.initState();
    name = TextEditingController(text: widget.state.name);
    bio = TextEditingController(text: widget.state.bio);
    restore();
  }
  void restore() {
    name.text = widget.state.name; bio.text = widget.state.bio;
    avatar = widget.state.avatar; color = widget.state.profileColor;
    background = widget.state.profileBackground; companion = widget.state.guideCompanion; googlePhoto = widget.state.useGooglePhoto;
    goal = widget.state.learningGoal; preferred = widget.state.preferredLesson;
    dirty = false;
  }
  void change(VoidCallback update) => setState(() { update(); dirty = true; });
  @override
  void dispose() { name.dispose(); bio.dispose(); super.dispose(); }
  Future<void> saveProfile() async {
    if (name.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Usa un alias de al menos 2 caracteres.')));
      return;
    }
    setState(() => saving = true);
    final state = widget.state;
    state.name = name.text.trim(); state.bio = bio.text.trim();
    state.avatar = avatar; state.profileColor = color;
    state.profileBackground = background; state.guideCompanion = companion; state.useGooglePhoto = googlePhoto;
    state.learningGoal = goal; state.preferredLesson = preferred;
    await state.save();
    if (!mounted) return;
    setState(() { saving = false; dirty = state.storageError != null; });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.storageError ?? '¡Tu perfil está listo!')));
  }
  Widget section(String title, List<Widget> children) => Card(child: Padding(
    padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: navy)),
        const SizedBox(height: 16), ...children])));
  Widget badge(String title, String description, IconData icon, bool earned) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 4),
    leading: CircleAvatar(backgroundColor: earned ? mint : const Color(0xFFF0F2F2),
      child: Icon(earned ? icon : Icons.lock_outline, color: earned ? sea : const Color(0xFF60717A))),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(description), trailing: earned ? const Icon(Icons.check_circle, color: sea) : null);
  bool accountBusy = false;
  Future<void> accountAction(Future<void> Function() action, String success) async {
    if (accountBusy) return;
    setState(() => accountBusy = true);
    try {
      await action();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(accountMessage(e))));
    } finally { if (mounted) setState(() => accountBusy = false); }
  }
  Future<void> sendVerification() => accountAction(widget.state.accounts.sendVerification,
    'Enviamos el enlace de verificación. Revisa tu correo y la carpeta de spam.');
  Future<void> refreshAccount() => accountAction(widget.state.refreshAccount,
    'Se actualizó el estado de tu correo.');
  Future<void> logout() async {
    if (accountBusy) return;
    setState(() => accountBusy = true);
    try {
      await widget.state.logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(
        builder: (_) => Welcome(state: widget.state)), (_) => false);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(accountMessage(e))));
    } finally { if (mounted) setState(() => accountBusy = false); }
  }
  Future<void> clearProfile() async {
    final confirm = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      title: const Text('¿Borrar los datos locales?'),
      content: const Text('Se eliminarán la personalización y las evaluaciones de este perfil en este dispositivo. Tu cuenta seguirá existiendo. Se conservarán los ajustes de accesibilidad y los enlaces de videos.'),
      actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Borrar'))]));
    if (confirm != true) return;
    await widget.state.clear();
    if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute<void>(
      builder: (_) => widget.state.signedIn ? Home(state: widget.state) : Welcome(state: widget.state)), (_) => false);
  }
  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final fullAttempts = state.attempts.where((a) => !a.reviewOnly).toList();
    final best = fullAttempts.isEmpty ? null : fullAttempts.map((a) => a.percentage).reduce((a, b) => a > b ? a : b);
    final tint = profileColors[color];
    return PageBody(children: [
      const Heading('Mi perfil'), const Text('Haz tuyo este espacio y mira cuánto has avanzado.'),
      const SizedBox(height: 22),
      Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(colors: [gardenColors[background], Color.lerp(gardenColors[background], Colors.white, .75)!]),
        border: Border.all(color: Color.lerp(tint, Colors.white, .65)!)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 18, runSpacing: 16, crossAxisAlignment: WrapCrossAlignment.center, children: [
            ProfileAvatar(state: state, avatar: avatar, color: color, name: name.text, usePhoto: googlePhoto, radius: 42),
            const Tag('MI ESPACIO VITALINK', icon: Icons.favorite_outline, background: Colors.white)]),
          const SizedBox(height: 18),
          Text(name.text.trim().isEmpty ? 'Tu alias' : name.text.trim(),
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: navy)),
          const SizedBox(height: 6),
          Text(bio.text.trim().isEmpty ? 'Cada paso que aprendes puede hacer la diferencia.' : bio.text.trim()),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Tag(goal, icon: Icons.flag_outlined, background: Colors.white),
            if (dirty) const Tag('Vista previa · sin guardar', icon: Icons.edit_outlined, background: Colors.white)]),
        ])),
      const SizedBox(height: 20),
      section('Elige tu avatar', [
        const Text('Toca un avatar para verlo en tu perfil y en el menú.'), const SizedBox(height: 16),
        Wrap(spacing: 10, runSpacing: 10, children: [for (int i = 0; i < profileAnimals.length; i++)
          Semantics(selected: avatar == i, child: Tooltip(message: profileAnimalNames[i], child: OutlinedButton(
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(12),
              backgroundColor: avatar == i ? mint : Colors.white,
              side: BorderSide(color: avatar == i ? sea : const Color(0xFFCEDBD6), width: avatar == i ? 2 : 1)),
            onPressed: saving ? null : () => change(() => avatar = i), child: Column(mainAxisSize: MainAxisSize.min, children: [
              UserAvatar(avatar: i, color: color, name: name.text, radius: 22), const SizedBox(height: 6),
              Text(profileAnimalNames[i], style: const TextStyle(fontSize: 12)),
              if (avatar == i) const Icon(Icons.check, size: 16, color: sea),
            ]))))]),
        const SizedBox(height: 24), const Text('Tu color', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [for (int i = 0; i < profileColors.length; i++)
          Semantics(selected: color == i, child: Tooltip(message: profileColorNames[i], child: IconButton(
            tooltip: profileColorNames[i], onPressed: saving ? null : () => change(() => color = i),
            style: IconButton.styleFrom(backgroundColor: profileColors[i], minimumSize: const Size(48, 48),
              side: BorderSide(color: color == i ? navy : Colors.transparent, width: 3)),
            icon: Icon(color == i ? Icons.check : Icons.circle, color: Colors.white, size: color == i ? 22 : 10))))]),
      ]),
      section('Tu ambiente y tu guía', [
        const Text('Elige el fondo de tu perfil'), const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [for (int i = 0; i < gardenNames.length; i++)
          ChoiceChip(label: Text(gardenNames[i]), selected: background == i,
            backgroundColor: gardenColors[i], onSelected: saving ? null : (_) => change(() => background = i))]),
        const SizedBox(height: 20), const Text('¿Quién te acompaña?'), const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [for (int i = 0; i < 2; i++)
          ChoiceChip(label: Text('${profileAnimals[i]} ${profileAnimalNames[i]}'), selected: companion == i,
            onSelected: saving ? null : (_) => change(() => companion = i))]),
        if (state.account?.photoUrl != null) SwitchListTile(contentPadding: EdgeInsets.zero,
          title: const Text('Usar mi foto de Google'), subtitle: const Text('Puedes volver a tu avatar cuando quieras.'),
          value: googlePhoto, onChanged: saving ? null : (value) => change(() => googlePhoto = value)),
        const SizedBox(height: 8), const Text('Pulsa Guardar cambios para conservar tu elección.'),
      ]),
      section('Sobre ti', [
        TextField(controller: name, enabled: !saving, maxLength: 32,
          onChanged: (_) => change(() {}), decoration: const InputDecoration(labelText: 'Alias',
            helperText: 'Así te saludaremos en el inicio', prefixIcon: Icon(Icons.person_outline))),
        const SizedBox(height: 14),
        TextField(controller: bio, enabled: !saving, maxLength: 160, minLines: 2, maxLines: 3,
          onChanged: (_) => change(() {}), decoration: const InputDecoration(labelText: 'Una frase sobre ti',
            hintText: 'Por ejemplo: quiero aprender para ayudar a mi familia')),
        const SizedBox(height: 14), const Text('¿Qué te gustaría lograr?', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [for (final option in learningGoals)
          ChoiceChip(label: Text(option), selected: goal == option,
            onSelected: saving ? null : (_) => change(() => goal = option))]),
        const SizedBox(height: 20), const Text('Módulo favorito', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6), const Text('Aparecerá primero en el inicio.', style: TextStyle(fontSize: 12)),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 8, children: [for (final lesson in lessons)
          ChoiceChip(avatar: Icon(lesson.id == 'rcp' ? Icons.favorite_outline : Icons.directions_walk, size: 18),
            label: Text(lesson.name), selected: preferred == lesson.id,
            onSelected: saving ? null : (_) => change(() => preferred = lesson.id))]),
        const SizedBox(height: 24),
        FilledButton.icon(onPressed: saving ? null : saveProfile, icon: const Icon(Icons.check),
          label: Text(saving ? 'Guardando…' : 'Guardar cambios')),
        if (dirty) TextButton(onPressed: saving ? null : () => setState(restore), child: const Text('Descartar cambios')),
        const SizedBox(height: 8), const Text('Tu personalización se guarda en este dispositivo.', style: TextStyle(fontSize: 12)),
      ]),
      const Heading('Tu recorrido'),
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth >= 560 && MediaQuery.textScalerOf(context).scale(1) < 1.4 ? 3 : 1;
        final width = (box.maxWidth - (columns - 1) * 12) / columns;
        return Wrap(spacing: 12, runSpacing: 12, children: [
          SizedBox(width: width, child: ProfileStat('${state.studied.length}/2', 'Módulos revisados', Icons.menu_book_outlined)),
          SizedBox(width: width, child: ProfileStat('${fullAttempts.length}', 'Prácticas evaluadas', Icons.checklist_outlined)),
          SizedBox(width: width, child: ProfileStat(best == null ? '—' : '$best%', 'Mejor resultado', Icons.emoji_events_outlined)),
        ]);
      }),
      const SizedBox(height: 18),
      section('Tus insignias', [
        const Text('Se desbloquean con tu actividad dentro de la app.'),
        badge('Primer paso', 'Revisa por completo tu primer módulo.', Icons.auto_stories_outlined, state.studied.isNotEmpty),
        badge('De la teoría a la práctica', 'Termina una práctica y su cuestionario.', Icons.flag_outlined, fullAttempts.isNotEmpty),
        badge('Dos escenarios, más aprendizaje', 'Completa una evaluación de RCP y otra de torceduras.', Icons.explore_outlined,
          fullAttempts.any((a) => a.lesson == 'rcp') && fullAttempts.any((a) => a.lesson == 'torcedura')),
        badge('Todas correctas', 'Logra 100% en un cuestionario.', Icons.star_outline, fullAttempts.any((a) => a.total > 0 && a.percentage == 100)),
        const SizedBox(height: 10), const Text('Las insignias reflejan actividad y respuestas; no certifican habilidades físicas.', style: TextStyle(fontSize: 12)),
      ]),
      section('A tu manera', [
        ListTile(leading: const Icon(Icons.accessibility_new), title: const Text('Texto, voz y accesibilidad'),
          subtitle: const Text('Ajusta la lectura a tu ritmo'), trailing: const Icon(Icons.chevron_right),
          onTap: () => push(context, AccessibilityPage(state: state))),
        const Divider(),
        ListTile(leading: const Icon(Icons.translate), title: const Text('Glosario de términos'),
          trailing: const Icon(Icons.chevron_right), onTap: () => push(context, const GlossaryPage())),
        ListTile(leading: const Icon(Icons.info_outline), title: const Text('Fuentes y alcance'),
          trailing: const Icon(Icons.chevron_right), onTap: () => push(context, Sources())),
        ExpansionTile(tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          leading: const Icon(Icons.video_settings), title: const Text('Opciones del equipo'), children: [
            ListTile(title: const Text('Videos del equipo'), subtitle: const Text('Configurar enlaces para los módulos'),
              onTap: () => push(context, VideoSettingsPage(state: state)))]),
      ]),
      section('Tu cuenta', [
        ListTile(leading: Icon(state.signedIn ? Icons.verified_user_outlined : Icons.person_outline),
          title: Text(state.signedIn ? state.account!.email : 'Estás como invitado'),
          subtitle: Text(state.signedIn ?
            (state.account!.google ? 'Acceso con Google' : state.account!.emailVerified ? 'Correo verificado' : 'Correo pendiente de verificar') :
            'Crea una cuenta para tener un perfil independiente.')),
        if (!state.signedIn) ...[
          FilledButton(onPressed: () => push(context, Access(state: state, register: true)), child: const Text('Crear cuenta')),
          TextButton(onPressed: () => push(context, Access(state: state, register: false)), child: const Text('Ya tengo cuenta')),
        ],
        if (state.signedIn && !state.account!.emailVerified && !state.account!.google) ...[
          TextButton.icon(onPressed: accountBusy ? null : sendVerification,
            icon: const Icon(Icons.mark_email_unread_outlined), label: const Text('Enviar correo de verificación')),
          TextButton(onPressed: accountBusy ? null : refreshAccount, child: const Text('Ya verifiqué mi correo')),
        ],
      ]),
      const Note('El perfil y los resultados se guardan por cuenta en este dispositivo. Todavía no se sincronizan en la nube. Los avances como invitado se conservan por separado.'),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.logout), title: Text(state.signedIn ? 'Cerrar sesión' : 'Salir del modo invitado'),
          subtitle: const Text('Conserva tu perfil y tus resultados en este dispositivo'),
          enabled: !accountBusy, onTap: logout),
        const Divider(height: 1),
        ListTile(leading: const Icon(Icons.delete_outline, color: Color(0xFFB42339)),
          title: const Text('Borrar datos locales de este perfil', style: TextStyle(color: Color(0xFFB42339))), enabled: !accountBusy, onTap: clearProfile),
      ])),
    ]);
  }
}

class Sources extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Fuentes y alcance')),
    body: PageBody(children: [
      const Heading('Un apoyo para aprender'),
      const Text('Prototipo académico del Equipo 8. Solo RCP para adultos y decisiones iniciales ante torceduras. No realiza diagnósticos ni certifica competencias.'),
      for (final lesson in lessons) ...[Heading(lesson.name), SelectableText(lesson.source)],
      const Note('Contenido consultado el 11/10/2026. Antes de una práctica física o uso educativo formal, solicita revisión de una persona instructora capacitada. En una emergencia real, solicita ayuda al 911.'),
      const Heading('Integración física pendiente'),
      const Text('El FSR del pecho y el sensor de flexión del tobillo se conectarán al ESP32. Será necesario ajustar umbrales y comprobar eventos. Por ahora, cada señal se introduce manualmente y se identifica como simulada.'),
    ]));
}
