import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'content.dart';
import 'visual.dart';
import 'state.dart';
import 'learning.dart' show isSecureVideoUrl, SpeechControls, spanishVoices;
import 'main.dart' show PageBody, Heading, Note;

class AccessibilityPage extends StatelessWidget {
  const AccessibilityPage({super.key, required this.state});
  final AppState state;
  Widget section(IconData icon, String title, String subtitle, List<Widget> children) => Card(
    child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CircleAvatar(backgroundColor: mint, child: Icon(icon, color: sea)), const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: navy)),
          const SizedBox(height: 6), Text(subtitle),
        ])),
      ]), const SizedBox(height: 22), ...children,
    ])));
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: state, builder: (context, _) {
    final textSettings = section(Icons.text_fields_rounded, 'Texto a tu medida',
      'Elige el tamaño que te resulte más cómodo.', [
      Wrap(spacing: 8, runSpacing: 8, children: [for (final value in const [1.0, 1.2, 1.4, 1.6])
        ChoiceChip(key: ValueKey('text-size-$value'), label: Text('${(value * 100).round()}%'),
          selected: (state.textScale - value).abs() < .01,
          onSelected: (_) => state.updateAccessibility(scale: value))]),
      const SizedBox(height: 12),
      Slider(value: state.textScale, min: 1, max: 1.6, divisions: 3,
        label: '${(state.textScale * 100).round()}%',
        semanticFormatterCallback: (v) => '${(v * 100).round()} por ciento',
        onChanged: (v) => state.updateAccessibility(scale: v)),
      const Text('Se suma al tamaño de texto que ya usa tu dispositivo.', style: TextStyle(fontSize: 12, height: 1.5)),
    ]);
    final contrastSettings = section(Icons.contrast_rounded, 'Controles más visibles',
      'Refuerza los bordes y el color de los controles.', [
      SwitchListTile(contentPadding: EdgeInsets.zero,
        title: const Text('Mayor contraste', style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(state.highContrast ? 'Activado' : 'Desactivado'),
        value: state.highContrast, onChanged: (v) => state.updateAccessibility(contrast: v)),
    ]);
    final preview = Card(color: const Color(0xFFE7F2EE), child: Padding(padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Tag('VISTA PREVIA', icon: Icons.visibility_outlined, background: Colors.white),
        const SizedBox(height: 24),
        const Icon(Icons.menu_book_rounded, size: 46, color: sea), const SizedBox(height: 18),
        const Text('Aprende a tu ritmo', style: TextStyle(fontSize: 23, height: 1.3, fontWeight: FontWeight.w800, color: navy)),
        const SizedBox(height: 12),
        const Text('Lee con calma, escucha las explicaciones y vuelve a consultar los pasos cuando lo necesites.', style: TextStyle(fontSize: 16, height: 1.65)),
        const SizedBox(height: 22), const Divider(), const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Tag('Texto ${(state.textScale * 100).round()}%', icon: Icons.text_fields, background: Colors.white),
          Tag(state.highContrast ? 'Contraste reforzado' : 'Contraste estándar', icon: Icons.contrast, background: Colors.white),
        ]),
        const SizedBox(height: 16), const Text('Este ejemplo usa el mismo tamaño de texto que el resto de la app.', style: TextStyle(fontSize: 12)),
      ])));
    return Scaffold(appBar: AppBar(title: const Text('Texto y accesibilidad')),
      body: Align(alignment: Alignment.topCenter, child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100), child: ListView(
          key: const PageStorageKey('accessibility-page'),
          padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 18 : 30), children: [
          Container(padding: const EdgeInsets.all(26), decoration: BoxDecoration(
            color: const Color(0xFFE0F0EB), borderRadius: BorderRadius.circular(26)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Tag('VITALINK A TU MANERA', icon: Icons.accessibility_new, background: Colors.white),
              const SizedBox(height: 20),
              const Text('Una experiencia\nmás cómoda para ti', style: TextStyle(fontSize: 30, height: 1.18, fontWeight: FontWeight.w800, color: navy)),
              const SizedBox(height: 14), const Text('Ajusta cómo lees y escuchas el contenido. Los cambios se aplican a toda la app.'),
              const SizedBox(height: 18),
              const Tag('Se guardan automáticamente', icon: Icons.save_outlined, background: Colors.white),
            ])),
          const SizedBox(height: 24),
          LayoutBuilder(builder: (context, box) {
            if (box.maxWidth > 840 && MediaQuery.textScalerOf(context).scale(1) < 1.4) {
              return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(flex: 6, child: Column(children: [textSettings, contrastSettings])),
                const SizedBox(width: 20), Expanded(flex: 5, child: preview)]);
            }
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [textSettings, contrastSettings, preview]);
          }),
          const SizedBox(height: 8),
          section(Icons.headphones_rounded, 'Escucha a tu ritmo',
            'Elige una velocidad y una voz con la que te sientas a gusto.', [
            const Text('Velocidad de lectura', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final item in const [(0.85, 'Pausada', '0.85×'), (1.0, 'Normal', '1×'), (1.15, 'Rápida', '1.15×')])
                ChoiceChip(key: ValueKey('speech-rate-${item.$1}'),
                  label: Text('${item.$2} · ${item.$3}'), selected: (state.speechRate - item.$1).abs() < .01,
                  onSelected: (_) => state.updateAccessibility(rate: item.$1)),
            ]),
            const SizedBox(height: 24),
            VoicePicker(state: state, showHeading: false),
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(
              color: const Color(0xFFF1F6F4), borderRadius: BorderRadius.circular(18)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Así suena tu configuración', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8), const Text('“Bienvenido a Vitalink. Aprende, practica y refuerza.”'),
                SpeechControls(key: ValueKey('${state.speechRate}_${state.ttsVoice}'),
                  playLabel: 'Probar voz', text: 'Bienvenido a Vitalink. Aprende, practica y refuerza.',
                  rate: state.speechRate, selectedVoice: state.ttsVoice),
              ])),
            const SizedBox(height: 14),
            const Text('Las voces dependen del navegador o dispositivo; algunas necesitan internet.', style: TextStyle(fontSize: 12, height: 1.5)),
          ]),
          if (state.storageError != null) Semantics(liveRegion: true, child: Note(state.storageError!)),
          const SizedBox(height: 8),
          section(Icons.restart_alt_rounded, 'Volver a empezar',
            'Restablece el texto a 100%, el contraste estándar y la velocidad normal. Conserva la voz elegida.', [
            Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(
              onPressed: () => state.updateAccessibility(scale: 1, contrast: false, rate: 1),
              icon: const Icon(Icons.restart_alt), label: const Text('Restablecer ajustes'))),
          ]),
          const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text(
            'Tus preferencias se conservan en este dispositivo. Puedes cambiarlas cuando lo necesites.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12, height: 1.5))),
        ]))));
  });
}

class VideoSettingsPage extends StatefulWidget {
  const VideoSettingsPage({super.key, required this.state});
  final AppState state;
  @override
  State<VideoSettingsPage> createState() => _VideoSettingsPageState();
}
class _VideoSettingsPageState extends State<VideoSettingsPage> {
  final form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> fields;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    fields = {for (final lesson in lessons) lesson.id:
      TextEditingController(text: widget.state.videoUrls[lesson.id] ?? '')};
  }
  @override
  void dispose() { for (final controller in fields.values) { controller.dispose(); } super.dispose(); }
  Future<void> save() async {
    if (!(form.currentState?.validate() ?? false)) return;
    setState(() => saving = true);
    for (final item in fields.entries) {
      await widget.state.setVideo(item.key, item.value.text);
    }
    if (!mounted) return;
    setState(() => saving = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:
      Text(widget.state.storageError ?? 'Enlaces guardados. Aparecerán en cada módulo.')));
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Videos del equipo')),
    body: PageBody(children: [
      const Heading('Agrega sus demostraciones'),
      const Text('Pega un enlace HTTPS a un video revisado por el equipo y su instructor. Se abrirá fuera de la app; no se descarga ni se reproduce dentro del prototipo.'),
      const Note('La app no verifica el contenido del enlace. Usa material que tengan permiso de compartir. No pegues datos ni enlaces privados de participantes.'),
      Form(key: form, child: Column(children: [
        for (final lesson in lessons) Padding(padding: const EdgeInsets.symmetric(vertical: 12),
          child: TextFormField(controller: fields[lesson.id], keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: 'Video de ${lesson.name}', hintText: 'https://…'),
            validator: (v) => (v ?? '').trim().isEmpty || isSecureVideoUrl(v!) ? null :
              'Escribe una dirección HTTPS completa o deja el campo vacío.')),
        FilledButton(onPressed: saving ? null : save,
          child: Text(saving ? 'Guardando…' : 'Guardar enlaces')),
      ])),
      const Text('Deja el campo vacío para quitar el enlace. No se incluyen videos de demostración inventados.'),
    ]));
}


class VoicePicker extends StatefulWidget {
  const VoicePicker({super.key, required this.state, this.showHeading = true});
  final AppState state;
  final bool showHeading;
  @override
  State<VoicePicker> createState() => _VoicePickerState();
}
class _VoicePickerState extends State<VoicePicker> {
  final engine = FlutterTts();
  List<Map<String, String>> voices = [];
  bool loading = true;
  String? error;
  @override
  void initState() { super.initState(); refresh(); }
  Future<void> refresh() async {
    setState(() { loading = true; error = null; });
    try {
      var result = spanishVoices(await engine.getVoices);
      // Los navegadores pueden tardar en publicar sus voces.
      if (result.isEmpty) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (!mounted) return;
        result = spanishVoices(await engine.getVoices);
      }
      if (mounted) setState(() { voices = result; loading = false; });
    } catch (_) {
      if (mounted) setState(() { loading = false; error = 'No se pudo consultar la lista de voces.'; });
    }
  }
  @override
  Widget build(BuildContext context) {
    final chosen = widget.state.ttsVoice;
    final selected = chosen == null ? -1 : voices.indexWhere((v) =>
      v['name'] == chosen['name'] && v['locale'] == chosen['locale']);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (widget.showHeading) const Heading('Voz en español')
      else const Text('Voz en español', style: TextStyle(fontWeight: FontWeight.w700)),
      const SizedBox(height: 12),
      if (loading) const Padding(padding: EdgeInsets.all(12), child: Text('Buscando voces…'))
      else DropdownButtonFormField<int>(
        key: ValueKey('${voices.length}_${chosen.toString()}'),
        initialValue: selected,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Voz para la lectura', prefixIcon: Icon(Icons.record_voice_over_outlined)),
        items: [
          const DropdownMenuItem(value: -1, child: Text('Automática en español')),
          for (var i = 0; i < voices.length; i++) DropdownMenuItem(value: i,
            child: Text('${voices[i]['name']} (${voices[i]['locale']})',
              maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (index) async {
          if (index == null) return;
          await widget.state.selectVoice(index < 0 ? null : voices[index]);
        },
      ),
      if (error != null) Text(error!),
      if (!loading && voices.isEmpty) const Text('No se encontraron voces en español. Instala una voz en tu dispositivo o vuelve a buscar.'),
      TextButton.icon(onPressed: loading ? null : refresh,
        icon: const Icon(Icons.refresh), label: const Text('Actualizar voces')),
    ]);
  }
}
