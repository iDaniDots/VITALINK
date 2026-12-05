import 'package:flutter/material.dart';
import 'content.dart';
import 'state.dart';
import 'visual.dart';

int reviewedSteps(AppState state, Lesson lesson) => state.studied.contains(lesson.id) ? lesson.blocks.length :
  (state.lessonSteps[lesson.id] ?? 0).clamp(0, lesson.blocks.length).toInt();
String lessonAction(AppState state, Lesson lesson) => state.studied.contains(lesson.id) ? 'Repasar módulo' :
  (state.lessonPositions.containsKey(lesson.id) && (state.lastLesson == lesson.id || reviewedSteps(state, lesson) > 0)) ? 'Continuar' : 'Comenzar';
Lesson suggestedLesson(AppState state) {
  final pending = lessons.where((l) => !state.studied.contains(l.id)).toList();
  if (pending.isEmpty) return lessons.firstWhere((l) => l.id == state.preferredLesson, orElse: () => lessons.first);
  return pending.firstWhere((l) => l.id == state.lastLesson,
    orElse: () => pending.firstWhere((l) => l.id == state.preferredLesson, orElse: () => pending.first));
}

class LearningLibrary extends StatelessWidget {
  const LearningLibrary({super.key, required this.state, required this.onOpen, required this.onPractice, required this.onGlossary});
  final AppState state;
  final ValueChanged<Lesson> onOpen, onPractice;
  final VoidCallback onGlossary;
  Widget module(Lesson lesson) {
    final reviewed = reviewedSteps(state, lesson);
    final complete = state.studied.contains(lesson.id);
    return Card(key: ValueKey('library-module-${lesson.id}'), clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(children: [AspectRatio(aspectRatio: 2, child: Image.asset(
          'assets/illustrations/${lesson.id == 'rcp' ? 'rcp_2' : 'torcedura_0'}.png', fit: BoxFit.cover,
          excludeFromSemantics: true)),
          Positioned(top: 14, left: 14, child: Tag(complete ? 'REVISADO' : reviewed > 0 ? 'EN CURSO' : 'PARA COMENZAR',
            icon: complete ? Icons.task_alt : Icons.menu_book_outlined, background: Colors.white))]),
        Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(lesson.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: navy)),
          const SizedBox(height: 8), Text(lesson.subtitle), const SizedBox(height: 18),
          Text('$reviewed de ${lesson.blocks.length} pasos revisados', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10), LinearProgressIndicator(value: reviewed / lesson.blocks.length,
            semanticsLabel: 'Pasos revisados de ${lesson.name}'),
          const SizedBox(height: 14),
          const Wrap(spacing: 8, runSpacing: 8, children: [Tag('Imágenes', icon: Icons.image_outlined), Tag('Audio', icon: Icons.headphones_outlined)]),
          const SizedBox(height: 12),
          // Separa el estado bool del temario del offset double de la lista.
          ExpansionTile(key: PageStorageKey('library-outline-${lesson.id}'),
            tilePadding: EdgeInsets.zero, title: const Text('Qué vas a aprender'),
            children: [for (int i = 0; i < lesson.blocks.length; i++) Padding(padding: const EdgeInsets.only(bottom: 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(i < reviewed ? Icons.check_circle_outline : Icons.radio_button_unchecked, size: 19, color: sea),
                const SizedBox(width: 10), Expanded(child: Text('${i + 1}. ${lesson.blocks[i].$1}'))]))]),
          const SizedBox(height: 18),
          FilledButton.icon(key: ValueKey('library-open-${lesson.id}'), onPressed: () => onOpen(lesson),
            icon: Icon(complete ? Icons.refresh : Icons.arrow_forward), label: Text(lessonAction(state, lesson))),
          if (complete) ...[const SizedBox(height: 10), OutlinedButton.icon(onPressed: () => onPractice(lesson),
            icon: const Icon(Icons.play_arrow), label: const Text('Pasar a la práctica'))],
        ])),
      ]));
  }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: state, builder: (context, _) {
    final ordered = [...lessons]..sort((a, b) => (a.id == state.preferredLesson ? 0 : 1).compareTo(b.id == state.preferredLesson ? 0 : 1));
    return Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100),
      child: ListView(key: const PageStorageKey('learning-library'),
        padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 18 : 30), children: [
        Container(padding: const EdgeInsets.all(26), decoration: BoxDecoration(color: mint, borderRadius: BorderRadius.circular(26)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Tag('TU BIBLIOTECA', icon: Icons.auto_stories_outlined, background: Colors.white),
            const SizedBox(height: 18), const Text('¿Qué quieres aprender hoy?',
              style: TextStyle(fontSize: 30, height: 1.2, fontWeight: FontWeight.w800, color: navy)),
            const SizedBox(height: 12), const Text('Explora los pasos, escucha las explicaciones y después pasa a la práctica.'),
            const SizedBox(height: 18), Tag('${state.studied.where((id) => lessons.any((l) => l.id == id)).length} de 2 módulos revisados',
              icon: Icons.task_alt, background: Colors.white),
          ])),
        const SizedBox(height: 24),
        LayoutBuilder(builder: (context, box) => box.maxWidth > 720 && MediaQuery.textScalerOf(context).scale(1) < 1.4 ?
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: module(ordered[0])),
            const SizedBox(width: 22), Expanded(child: module(ordered[1]))]) : Column(children: ordered.map(module).toList())),
        const SizedBox(height: 12),
        Card(child: ListTile(leading: const CircleAvatar(backgroundColor: mint, child: Icon(Icons.translate, color: sea)),
          title: const Text('¿Hay una palabra que no conoces?', style: TextStyle(fontWeight: FontWeight.w700)),
          subtitle: const Text('Consulta el glosario de términos'), trailing: const Icon(Icons.chevron_right), onTap: onGlossary)),
        const Padding(padding: EdgeInsets.symmetric(vertical: 16), child: Text('Tu avance se guarda al pasar de un paso a otro. La práctica física se realiza con el muñeco y la orientación de un instructor.',
          style: TextStyle(fontSize: 12, height: 1.5))),
      ])));
  });
}
