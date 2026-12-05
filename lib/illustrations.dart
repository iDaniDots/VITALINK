import 'package:flutter/material.dart';

class LessonIllustration {
  const LessonIllustration(this.file, this.description);
  final String file, description;
  String get path => 'assets/illustrations/$file.png';
}

const lessonIllustrations = <String, List<LessonIllustration>>{
  'rcp': [
    LessonIllustration('rcp_0', 'Dos personajes animales revisan una introducción a RCP junto a un muñeco de trapo.'),
    LessonIllustration('rcp_1', 'Un personaje solicita ayuda por teléfono y otra acerca un equipo de entrenamiento junto al muñeco.'),
    LessonIllustration('rcp_2', 'Un personaje se prepara para practicar con el muñeco sobre una base firme.'),
    LessonIllustration('rcp_3', 'Representación conceptual del muñeco, una bolsa de aire y componentes para registrar eventos.'),
  ],
  'torcedura': [
    LessonIllustration('torcedura_0', 'Un personaje sentado comenta molestias en el tobillo con un acompañante.'),
    LessonIllustration('torcedura_1', 'La actividad se ha detenido y el tobillo permanece apoyado sin forzarlo.'),
    LessonIllustration('torcedura_2', 'Pierna del muñeco apoyada sobre cojines con una compresa fría envuelta en tela junto al tobillo.'),
    LessonIllustration('torcedura_3', 'Un personaje consulta a un profesional de salud sobre una lesión de tobillo.'),
    LessonIllustration('torcedura_4', 'Representación conceptual de un sensor de flexión colocado en el tobillo del muñeco de trapo.'),
  ],
};

class StepIllustration extends StatelessWidget {
  const StepIllustration({super.key, required this.illustration});
  final LessonIllustration illustration;
  Widget picture() => Image.asset(
    illustration.path, fit: BoxFit.contain,
    semanticLabel: illustration.description,
    errorBuilder: (context, error, stack) => const Center(child: Padding(
      padding: EdgeInsets.all(24), child: Text('No se pudo cargar la ilustración. Puedes continuar con la explicación escrita.'))),
  );
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      Material(color: const Color(0xFFEAF1FC), borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: () => showDialog<void>(context: context, builder: (dialogContext) => Dialog(
          insetPadding: const EdgeInsets.all(16), child: Column(mainAxisSize: MainAxisSize.min, children: [
            Align(alignment: Alignment.centerRight, child: IconButton(
              tooltip: 'Cerrar imagen', icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(dialogContext))),
            Flexible(child: InteractiveViewer(minScale: 1, maxScale: 4,
              child: picture())),
            Padding(padding: const EdgeInsets.all(16), child: Text(illustration.description)),
          ]))),
          child: Semantics(button: true, label: 'Ampliar ilustración',
            child: AspectRatio(aspectRatio: 3 / 2, child: picture())))),
      const SizedBox(height: 8),
      Text('Ilustración de apoyo · Toca para ampliar',
        style: Theme.of(context).textTheme.bodySmall),
    ]);
}
