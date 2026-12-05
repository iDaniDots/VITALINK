import 'package:flutter/material.dart';
import 'content.dart';
import 'state.dart';
import 'visual.dart';
import 'ble_link.dart';
import 'device_page.dart';

const gardenNames = ['Bosque', 'Cielo', 'Atardecer'];
const gardenColors = [Color(0xFFE4F3E9), Color(0xFFE6F0FC), Color(0xFFFFEEDD)];

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.state, this.radius = 24,
    this.avatar, this.color, this.name, this.usePhoto});
  final AppState state;
  final double radius;
  final int? avatar, color;
  final String? name;
  final bool? usePhoto;
  @override
  Widget build(BuildContext context) {
    final fallback = UserAvatar(avatar: avatar ?? state.avatar, color: color ?? state.profileColor,
      name: name ?? state.name, radius: radius);
    final photo = state.account?.photoUrl;
    if (!(usePhoto ?? state.useGooglePhoto) || photo == null || photo.isEmpty) return fallback;
    return ClipOval(child: SizedBox(width: radius * 2, height: radius * 2,
      child: Image.network(photo, fit: BoxFit.cover, semanticLabel: 'Foto de tu cuenta de Google',
        errorBuilder: (_, __, ___) => fallback)));
  }
}

class CompanionCard extends StatelessWidget {
  const CompanionCard({super.key, required this.state, required this.message,
    this.title, this.action, this.onAction, this.compact = false});
  final AppState state;
  final String message;
  final String? title, action;
  final VoidCallback? onAction;
  final bool compact;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: EdgeInsets.all(compact ? 16 : 20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        UserAvatar(avatar: state.guideCompanion, color: state.profileColor, name: '', radius: compact ? 18 : 25),
        const SizedBox(width: 12),
        Expanded(child: Text(title ?? '${state.guideCompanion == 1 ? 'Búho' : 'Venadito'}${compact ? ' te acompaña' : ', tu compañero'}',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: compact ? 16 : 18, color: navy))),
      ]),
      const SizedBox(height: 12), Text(message),
      if (action != null && onAction != null) ...[const SizedBox(height: 12),
        if (compact) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: onAction, child: Text(action!)))
        else OutlinedButton(onPressed: onAction, child: Text(action!, textAlign: TextAlign.center))],
    ])));
}

enum DeviceConnection { simulation, disconnected, connected }
class DeviceStatusPanel extends StatelessWidget {
  const DeviceStatusPanel({super.key, this.status = DeviceConnection.simulation, this.compact = false, this.link});
  final DeviceConnection status;
  final BleLink? link;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    if (link != null) return LiveDevicePanel(link: link!, compact: compact);
    final label = switch (status) {
      DeviceConnection.simulation => 'Muñeco en simulación',
      DeviceConnection.disconnected => 'Muñeco desconectado',
      DeviceConnection.connected => 'Muñeco conectado',
    };
    if (compact) return Card(child: ExpansionTile(
      leading: Icon(status == DeviceConnection.connected ? Icons.sensors :
        status == DeviceConnection.disconnected ? Icons.sensors_off : Icons.science_outlined, color: sea),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      subtitle: Text(switch (status) {
        DeviceConnection.simulation => 'Señales manuales · sin lecturas reales',
        DeviceConnection.disconnected => 'No se reciben datos del sensor',
        DeviceConnection.connected => 'Conexión activa',
      }, style: const TextStyle(fontSize: 12)),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [Text(switch (status) {
        DeviceConnection.simulation => 'Las señales se generan con los botones. En esta versión no se reciben lecturas del muñeco.',
        DeviceConnection.disconnected => 'La conexión se perdió. No se puede evaluar una acción con datos del sensor.',
        DeviceConnection.connected => 'Revisa los datos y las reglas de la actividad antes de comenzar.',
      })],
    ));
    return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Icon(status == DeviceConnection.connected ? Icons.sensors :
            status == DeviceConnection.disconnected ? Icons.sensors_off : Icons.science_outlined, color: sea),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8), Text(switch (status) {
          DeviceConnection.simulation => 'Las señales se generan con los botones. En esta versión no se reciben lecturas del muñeco.',
          DeviceConnection.disconnected => 'La conexión se perdió. No se puede evaluar una acción con datos del sensor.',
          DeviceConnection.connected => 'La conexión está activa. Revisa los datos y las reglas de la actividad antes de comenzar.',
        }),
      ])));
  }
}

class WelcomeSetup extends StatefulWidget {
  const WelcomeSetup({super.key, required this.state, required this.onDone});
  final AppState state;
  final VoidCallback onDone;
  @override
  State<WelcomeSetup> createState() => _WelcomeSetupState();
}
class _WelcomeSetupState extends State<WelcomeSetup> {
  late final name = TextEditingController(text: widget.state.name == 'Participante' ? '' : widget.state.name);
  late int companion = widget.state.guideCompanion;
  late String lesson = widget.state.preferredLesson;
  int step = 0;
  bool saving = false;
  String? error;
  @override
  void dispose() { name.dispose(); super.dispose(); }
  Future<void> next() async {
    if (saving) return;
    if (step == 0 && name.text.trim().length < 2) {
      setState(() => error = 'Escribe un nombre o alias de al menos 2 caracteres.'); return;
    }
    if (step < 2) { setState(() { step++; error = null; }); return; }
    setState(() { saving = true; error = null; });
    final s = widget.state;
    s.name = name.text.trim(); s.guideCompanion = companion;
    s.avatar = companion; s.preferredLesson = lesson; s.onboardingComplete = true;
    await s.save();
    if (!mounted) return;
    if (s.storageError != null) {
      s.onboardingComplete = false;
      setState(() { saving = false; error = s.storageError; }); return;
    }
    widget.onDone();
  }
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.topCenter,
    child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 650), child: ListView(
      padding: const EdgeInsets.all(24), children: [
        const Tag('TU ESPACIO VITALINK', icon: Icons.spa_outlined), const SizedBox(height: 20),
        Text(['¿Cómo quieres que te llamemos?', 'Elige quién te acompaña', '¿Por dónde comenzamos?'][step],
          style: const TextStyle(fontSize: 28, height: 1.2, fontWeight: FontWeight.w800, color: navy)),
        const SizedBox(height: 12), Text('Paso ${step + 1} de 3 · Puedes cambiarlo después en Perfil.'),
        const SizedBox(height: 14), LinearProgressIndicator(value: (step + 1) / 3),
        const SizedBox(height: 24),
        Card(child: Padding(padding: const EdgeInsets.all(22), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (step == 0) ...[
              const Text('Un nombre o alias es suficiente para hacer tuyo este espacio.'), const SizedBox(height: 18),
              TextField(key: const ValueKey('setup-name'), controller: name, maxLength: 64,
                decoration: const InputDecoration(labelText: 'Nombre o alias'),
                textCapitalization: TextCapitalization.words, textInputAction: TextInputAction.done,
                onSubmitted: (_) => next()),
            ],
            if (step == 1) ...[
              const Text('Venadito y Búho te darán pistas durante el aprendizaje.'), const SizedBox(height: 18),
              for (final i in [0, 1]) Padding(padding: const EdgeInsets.only(bottom: 12), child: OutlinedButton(
                key: ValueKey('setup-companion-$i'),
                style: OutlinedButton.styleFrom(backgroundColor: companion == i ? mint : Colors.white),
                onPressed: () => setState(() => companion = i),
                child: Column(children: [UserAvatar(avatar: i, color: 0, name: '', radius: 32),
                  const SizedBox(height: 8), Text('${profileAnimalNames[i]}${companion == i ? ' · Elegido' : ''}')]))),
            ],
            if (step == 2) ...[
              const Text('El tema que elijas aparecerá primero. Los dos estarán disponibles.'), const SizedBox(height: 18),
              for (final item in lessons) Padding(padding: const EdgeInsets.only(bottom: 12), child: OutlinedButton(
                key: ValueKey('setup-lesson-${item.id}'),
                style: OutlinedButton.styleFrom(backgroundColor: lesson == item.id ? mint : Colors.white),
                onPressed: () => setState(() => lesson = item.id),
                child: Column(children: [Icon(item.id == 'rcp' ? Icons.favorite_outline : Icons.directions_walk, size: 36),
                  const SizedBox(height: 8), Text(item.name), Text(item.subtitle, textAlign: TextAlign.center)]))),
            ],
          ]))),
        if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
          child: Semantics(liveRegion: true, child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)))),
        FilledButton(key: const ValueKey('setup-next'), onPressed: saving ? null : next,
          child: Text(saving ? 'Guardando…' : step == 2 ? 'Comenzar mi recorrido' : 'Continuar')),
        if (step > 0) TextButton(onPressed: saving ? null : () => setState(() => step--), child: const Text('Anterior')),
      ])));
}

class ModuleJourney extends StatelessWidget {
  const ModuleJourney({super.key, required this.state, required this.onLearn, required this.onPractice});
  final AppState state;
  final ValueChanged<Lesson> onLearn, onPractice;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(22),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text('Tu recorrido', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: navy)),
      const SizedBox(height: 8), const Text('Avanza a tu ritmo. Todas las etapas están disponibles para repasar.'),
      for (final lesson in lessons) ...[
        const SizedBox(height: 22), Text(lesson.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
        for (int i = 0; i < 3; i++) Builder(builder: (context) {
          final done = i == 0 ? (state.lessonSteps[lesson.id] ?? 0) > 0 || state.studied.contains(lesson.id) :
            i == 1 ? state.studied.contains(lesson.id) : state.attempts.any((a) => a.lesson == lesson.id && !a.reviewOnly);
          return Padding(padding: const EdgeInsets.only(top: 10), child: OutlinedButton(
            onPressed: () => i < 2 ? onLearn(lesson) : onPractice(lesson),
            child: Row(children: [CircleAvatar(backgroundColor: done ? mint : const Color(0xFFF0F3F2),
              child: Icon(done ? Icons.check : [Icons.explore_outlined, Icons.menu_book_outlined, Icons.quiz_outlined][i], color: sea)),
              const SizedBox(width: 12), Expanded(child: Text('${['Descubrir los pasos', 'Revisar el módulo', 'Practicar y responder'][i]}${done ? ' · Completado' : ''}'))])));
        }),
      ],
      const SizedBox(height: 22), const Text('Tus insignias', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      Wrap(spacing: 10, runSpacing: 10, children: [
        _badge('Primer módulo', state.studied.isNotEmpty),
        _badge('Primer intento', state.attempts.any((a) => !a.reviewOnly)),
        _badge('Explorador de ambos temas', lessons.every((l) => state.attempts.any((a) => a.lesson == l.id && !a.reviewOnly))),
      ]),
      const SizedBox(height: 10), const Text('Las insignias reflejan actividad en la app; no certifican habilidades físicas.', style: TextStyle(fontSize: 12)),
    ])));
  Widget _badge(String text, bool earned) => Chip(avatar: Icon(earned ? Icons.workspace_premium_outlined : Icons.lock_outline,
    size: 18, color: earned ? sea : Colors.grey), label: Text(text), backgroundColor: earned ? mint : null);
}

/// Vista orientativa del muñeco; la zona no representa una lectura real del sensor.
class AnkleFocus extends StatelessWidget {
  const AnkleFocus({super.key});
  @override
  Widget build(BuildContext context) => Card(clipBehavior: Clip.antiAlias, child: Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AspectRatio(aspectRatio: 1.5, child: Stack(fit: StackFit.expand, children: [
        Image.asset('assets/illustrations/torcedura_4.png', fit: BoxFit.contain,
          semanticLabel: 'Muñeco con zona de práctica en el tobillo',
          errorBuilder: (_, __, ___) => const Center(child: Icon(Icons.accessibility_new, size: 80))),
        const Positioned(left: 0, right: 0, top: 0, bottom: 0, child: CustomPaint(painter: _AnkleMarker())),
      ])),
      const Padding(padding: EdgeInsets.all(16), child: Text('Zona de práctica: tobillo del muñeco. La marca solo orienta; no es una medición.',
        style: TextStyle(fontWeight: FontWeight.w600))),
    ]));
}
class _AnkleMarker extends CustomPainter {
  const _AnkleMarker();
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * .48, size.height * .81);
    canvas.drawCircle(center, size.width * .075, Paint()..color = const Color(0x44167D8D));
    canvas.drawCircle(center, size.width * .075, Paint()..color = sea..style = PaintingStyle.stroke..strokeWidth = 3);
  }
  @override
  bool shouldRepaint(covariant _AnkleMarker oldDelegate) => false;
}
