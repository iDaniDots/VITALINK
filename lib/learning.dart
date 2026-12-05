import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'content.dart';
import 'illustrations.dart';
import 'state.dart';
import 'visual.dart';
import 'experience.dart';
import 'main.dart' show PageBody, Heading, Note, Preparation, push, ink, routeObserver;

const glossary = <String, String>{
  'RCP': 'Reanimación cardiopulmonar. En este prototipo se presenta una introducción a decisiones y ritmo de RCP solo con manos para adultos.',
  'DEA': 'Desfibrilador externo automático. Es el equipo que se menciona al solicitar ayuda en el escenario de RCP.',
  'Torcedura': 'Nombre cotidiano de una lesión por giro de una articulación. La aplicación no determina el tipo ni la gravedad de una lesión.',
  'Retroalimentación': 'Explicación que muestra la aplicación después de una respuesta para ayudarte a reconocer un acierto o un error.',
  'Compresión': 'Acción de presionar el pecho en el contexto de RCP. El botón de práctica solo representa un evento simulado.',
  'Sensor de flexión': 'Componente que registra cambios al doblarse. No diagnostica lesiones ni verifica un vendaje.',
  'FSR': 'Sensor resistivo de fuerza. Permite registrar fuerza aplicada tras calibrarlo; no mide directamente la profundidad de una compresión.',
  'Simulación': 'Actividad de práctica en un entorno de aprendizaje. Los botones del PMV generan eventos manuales, sin sensores conectados.',
};

class GlossaryPage extends StatelessWidget {
  const GlossaryPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Glosario')),
    body: PageBody(children: [
      const Heading('Palabras que encontrarás'),
      const Text('Toca una palabra para ver su explicación.'),
      for (final term in glossary.entries) Card(child: ExpansionTile(
        title: Text(term.key), childrenPadding: const EdgeInsets.all(16),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(term.value)])),
    ]));
}

bool isSecureVideoUrl(String input) {
  final uri = Uri.tryParse(input.trim());
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty &&
    uri.userInfo.isEmpty;
}

Future<void> openVideo(BuildContext context, String url) async {
  try {
    if (!isSecureVideoUrl(url)) throw StateError('invalid');
    if (!await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
      throw StateError('unavailable');
    }
  } catch (_) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No se pudo abrir el enlace. Revisa la conexión y el video configurado.')));
  }
}

class LessonPage extends StatefulWidget {
  const LessonPage({super.key, required this.state, required this.lesson});
  final AppState state;
  final Lesson lesson;
  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  int step = 0;
  bool saving = false;
  final scroll = ScrollController();
  @override
  void dispose() { scroll.dispose(); super.dispose(); }
  @override
  void initState() {
    super.initState();
    step = widget.state.studied.contains(widget.lesson.id) ? 0 :
      (widget.state.lessonPositions[widget.lesson.id] ?? 0).clamp(0, widget.lesson.blocks.length - 1).toInt();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.state.rememberLesson(widget.lesson.id, position: step, reviewed: 0);
    });
  }
  Future<void> move(int value) async {
    final previous = step;
    setState(() { step = value; saving = true; });
    if (scroll.hasClients) scroll.jumpTo(0);
    await widget.state.rememberLesson(widget.lesson.id, position: value, reviewed: value > previous ? previous + 1 : 0);
    if (mounted) setState(() => saving = false);
  }
  Future<void> finish() async {
    setState(() => saving = true);
    widget.state.studied.add(widget.lesson.id);
    await widget.state.rememberLesson(widget.lesson.id, position: step, reviewed: widget.lesson.blocks.length);
    if (!mounted) return;
    setState(() => saving = false);
    push(context, Preparation(state: widget.state, lesson: widget.lesson));
  }
  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final block = lesson.blocks[step];
    return Scaffold(
      appBar: AppBar(title: Text('Aprender: ${lesson.name}'), actions: [
        IconButton(tooltip: 'Abrir glosario', icon: const Icon(Icons.translate),
          onPressed: () => push(context, const GlossaryPage())),
      ]),
      body: Align(alignment: Alignment.topCenter, child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760), child: ListView(
          controller: scroll, padding: const EdgeInsets.all(24), children: [
            const Note('Material introductorio. La práctica física requiere orientación de un instructor y se realiza solo en un muñeco.'),
            Tag('${lesson.name} · Paso ${step + 1} de ${lesson.blocks.length}', icon: Icons.route_outlined),
            const SizedBox(height: 12),
            LinearProgressIndicator(value: (step + 1) / lesson.blocks.length,
              semanticsLabel: 'Avance de la lección, paso ${step + 1} de ${lesson.blocks.length}'),
            const SizedBox(height: 20),
            CompanionCard(state: widget.state, message: 'Observa la ilustración, revisa el paso y escucha el audio si te ayuda.'),
            const SizedBox(height: 16),
            StepIllustration(illustration: lessonIllustrations[lesson.id]![step]),
            const SizedBox(height: 20),
            Card(child: Padding(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Heading(block.$1), Text(block.$2, style: const TextStyle(fontSize: 18, color: ink, height: 1.65)),
              ]))),
            SpeechControls(key: ValueKey('${lesson.id}_$step'),
              text: '${block.$1}. ${block.$2}', rate: widget.state.speechRate, selectedVoice: widget.state.ttsVoice),
            if (step == 0) ...[
              const Heading('Antes de comenzar'),
              Text(lesson.id == 'rcp' ? 'RCP significa reanimación cardiopulmonar. DEA significa desfibrilador externo automático.' :
                'Este escenario presenta decisiones iniciales ante una lesión de tobillo. El sistema no realiza diagnósticos.'),
              TextButton.icon(onPressed: () => push(context, const GlossaryPage()),
                icon: const Icon(Icons.translate), label: const Text('Consultar palabras del módulo')),
            ],
            const SizedBox(height: 20),
            Wrap(spacing: 12, runSpacing: 12, children: [
              if (step > 0) OutlinedButton.icon(onPressed: saving ? null : () => move(step - 1),
                icon: const Icon(Icons.arrow_back), label: const Text('Paso anterior')),
              if (step < lesson.blocks.length - 1)
                FilledButton.icon(onPressed: saving ? null : () => move(step + 1),
                  icon: const Icon(Icons.arrow_forward), label: const Text('Siguiente paso'))
              else FilledButton.icon(onPressed: saving ? null : finish,
                icon: const Icon(Icons.play_arrow),
                label: Text(saving ? 'Guardando…' : 'Pasar a la práctica')),
            ]),
            const SizedBox(height: 24),
            if ((widget.state.videoUrls[lesson.id] ?? '').isNotEmpty)
              Card(child: ListTile(leading: const Icon(Icons.play_circle_outline, color: sea),
                title: const Text('Video del equipo'), subtitle: const Text('Ver la demostración de este módulo'),
                trailing: const Icon(Icons.open_in_new),
                onTap: () => openVideo(context, widget.state.videoUrls[lesson.id]!))),
            Card(child: ExpansionTile(leading: const Icon(Icons.library_books_outlined, color: sea),
              title: const Text('Fuente del contenido'), childrenPadding: const EdgeInsets.all(20),
              expandedCrossAxisAlignment: CrossAxisAlignment.start, children: [
                SelectableText(lesson.source), const SizedBox(height: 10),
                const Text('Pendiente de revisión por instructor del proyecto.'),
              ])),
          ]))),
    );
  }
}


double engineSpeechRate(double speed, {required bool web}) => web ? speed : speed * 0.5;

String narrationText(String input) => input
  .replaceAll(RegExp(r'\bRCP\b'), 'reanimación cardiopulmonar')
  .replaceAll(RegExp(r'\bDEA\b'), 'desfibrilador externo automático')
  .replaceAllMapped(RegExp(r'(\d+)[–−-](\d+)'), (m) => 'de ${m[1]} a ${m[2]}');

List<Map<String, String>> spanishVoices(dynamic raw) {
  if (raw is! List) return [];
  final unique = <String, Map<String, String>>{};
  for (final item in raw) {
    if (item is! Map || item['name'] is! String || item['locale'] is! String) continue;
    final name = item['name'] as String, locale = item['locale'] as String;
    if (!locale.toLowerCase().replaceAll('_', '-').startsWith('es')) continue;
    unique['$name|$locale'] = {'name': name, 'locale': locale};
  }
  int priority(Map<String, String> v) {
    final name = v['name']!.toLowerCase();
    final natural = name.contains('natural') || name.contains('neural');
    final mexico = v['locale']!.toLowerCase().replaceAll('_', '-') == 'es-mx';
    return (natural ? 0 : 2) + (mexico ? 0 : 1);
  }
  final result = unique.values.toList();
  result.sort((a, b) {
    final order = priority(a).compareTo(priority(b));
    return order != 0 ? order : a['name']!.compareTo(b['name']!);
  });
  return result;
}

class SpeechControls extends StatefulWidget {
  const SpeechControls({super.key, required this.text, required this.rate, this.selectedVoice, this.playLabel = 'Escuchar este paso'});
  final String text;
  final String playLabel;
  final double rate;
  final Map<String, String>? selectedVoice;
  @override
  State<SpeechControls> createState() => _SpeechControlsState();
}
class _SpeechControlsState extends State<SpeechControls> with RouteAware {
  final voice = FlutterTts();
  bool speaking = false, loading = false;
  String? error;
  int operation = 0;
  @override
  void initState() {
    super.initState();
    voice.setCompletionHandler(() { if (mounted) setState(() => speaking = false); });
    voice.setCancelHandler(() { if (mounted) setState(() => speaking = false); });
    voice.setErrorHandler((_) {
      if (mounted) setState(() { speaking = false; loading = false;
        error = 'No se pudo reproducir el audio. Revisa que el dispositivo tenga una voz en español.'; });
    });
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    routeObserver.unsubscribe(this);
    final route = ModalRoute.of(context);
    if (route != null) routeObserver.subscribe(this, route);
  }
  @override
  void didPushNext() { stop(); }
  Future<void> speak() async {
    final current = ++operation;
    setState(() { loading = true; error = null; });
    try {
      final available = await voice.getVoices;
      final spanish = spanishVoices(available);
      final requested = widget.selectedVoice;
      Map<String, String>? chosen;
      if (requested != null && spanish.any((v) =>
          v['name'] == requested['name'] && v['locale'] == requested['locale'])) {
        chosen = requested;
      }
      chosen ??= spanish.isEmpty ? null : spanish.first;
      await voice.setLanguage(chosen?['locale'] ?? 'es-MX');
      if (chosen != null) await voice.setVoice(chosen);
      await voice.setSpeechRate(engineSpeechRate(widget.rate, web: kIsWeb));
      await voice.setPitch(1.0);
      await voice.setVolume(1);
      if (!mounted || current != operation) return;
      setState(() { speaking = true; loading = false; });
      final result = await voice.speak(narrationText(widget.text));
      if (result == 0 && mounted) setState(() { speaking = false;
        error = 'No hay una voz disponible. Activa una voz en español en tu dispositivo.'; });
    } catch (_) {
      if (mounted) setState(() { speaking = false; loading = false;
        error = 'La lectura no está disponible en este dispositivo. Puedes continuar con el texto.'; });
    }
  }
  Future<void> stop() async {
    operation++;
    try { await voice.stop(); } catch (_) { /* El texto sigue disponible. */ }
    if (mounted) setState(() { speaking = false; loading = false; });
  }
  @override
  void dispose() { operation++; routeObserver.unsubscribe(this); voice.stop().catchError((_) => null); super.dispose(); }
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Wrap(spacing: 12, runSpacing: 8, children: [
        OutlinedButton.icon(onPressed: loading || speaking ? null : speak,
          icon: const Icon(Icons.volume_up_outlined),
          label: Text(loading ? 'Preparando audio…' : widget.playLabel)),
        if (speaking) OutlinedButton.icon(onPressed: stop, icon: const Icon(Icons.stop),
          label: const Text('Detener lectura')),
      ]),
      if (error != null) Semantics(liveRegion: true, child: Note(error!)),
    ]));
}
