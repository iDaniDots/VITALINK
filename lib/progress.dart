import 'package:flutter/material.dart';
import 'content.dart';
import 'state.dart';
import 'visual.dart';
import 'experience.dart';

List<Attempt> orderedAttempts(Iterable<Attempt> input) {
  final indexed = input.indexed.toList();
  indexed.sort((a, b) {
    final byDate = a.$2.date.compareTo(b.$2.date);
    return byDate == 0 ? a.$1.compareTo(b.$1) : byDate;
  });
  return indexed.map((a) => a.$2).toList();
}

class ProgressStats {
  ProgressStats(Iterable<Attempt> input) : attempts = orderedAttempts(input);
  final List<Attempt> attempts;
  int? get average => attempts.isEmpty ? null :
    (attempts.fold<int>(0, (s, a) => s + a.percentage) / attempts.length).round();
  int? get best => attempts.isEmpty ? null : attempts.map((a) => a.percentage).reduce((a, b) => a > b ? a : b);
  int get seconds => attempts.fold<int>(0, (s, a) => s + a.seconds);
  Attempt? get latest => attempts.isEmpty ? null : attempts.last;
  int? get change => attempts.length < 2 ? null : attempts.last.percentage - attempts[attempts.length - 2].percentage;
}

String progressDate(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} · ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
String progressTime(int seconds) => seconds < 60 ? '$seconds s' : '${seconds ~/ 60} min ${seconds % 60} s';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key, required this.state, required this.onLearn,
    required this.onPractice, required this.onExplore});
  final AppState state;
  final ValueChanged<Lesson> onLearn, onPractice;
  final VoidCallback onExplore;
  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  String filter = 'all';
  int shown = 10;
  Widget panel(String title, List<Widget> children) => Card(child: Padding(
    padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: navy)),
        const SizedBox(height: 16), ...children])));
  void details(Attempt attempt) => showDialog<void>(context: context, builder: (c) => AlertDialog(
    title: Text(attempt.lesson == 'rcp' ? 'Detalle · RCP' : 'Detalle · Torceduras'),
    content: SizedBox(width: 460, child: SingleChildScrollView(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(progressDate(attempt.date)),
        if (attempt.reviewOnly) const Text('Repaso dirigido de preguntas anteriores'), const SizedBox(height: 16),
        Text('${attempt.percentage}%', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: sea)),
        Text('${attempt.correct} de ${attempt.total} respuestas correctas'),
        const SizedBox(height: 12), Text('Práctica y evaluación: ${progressTime(attempt.seconds)}'),
        if (attempt.physicalPractice) const Text('Práctica con tu muñeco conectado'),
        if (!attempt.physicalPractice && attempt.eventCount != null) Text('${attempt.eventCount} eventos manuales simulados'),
        const Divider(height: 28),
        const Text('Para repasar', style: TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        if (attempt.review == null) const Text('Este intento anterior no guardó el detalle de las respuestas. Puedes volver a revisar el módulo.')
        else if (attempt.review!.isEmpty) const Text('Respondiste todas las preguntas correctamente. Sigue repasando para reforzar lo aprendido.')
        else for (final item in attempt.review!) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text('• $item')),
        const SizedBox(height: 12),
        const Text('El resultado evalúa las respuestas del cuestionario, no la técnica física.', style: TextStyle(fontSize: 12)),
      ]))),
    actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cerrar'))]));

  Widget module(Lesson lesson) {
    final stats = ProgressStats(widget.state.attempts.where((a) => a.lesson == lesson.id && !a.reviewOnly));
    final read = widget.state.studied.contains(lesson.id);
    final delta = stats.change;
    final recommendation = !read ? 'Empieza por los pasos del módulo.' : stats.latest == null ?
      'Ya revisaste los pasos. Ahora prueba tus conocimientos.' : stats.latest!.correct < stats.latest!.total ?
      'Revisa las explicaciones de tu último intento y vuelve a practicar.' :
      'Buen resultado. Puedes repetir el escenario para reforzarlo.';
    return panel(lesson.name, [
      Wrap(spacing: 8, runSpacing: 8, children: [
        Tag(read ? 'Lectura revisada' : 'Lectura pendiente', icon: read ? Icons.check_circle_outline : Icons.menu_book_outlined),
        Tag('${stats.attempts.length} evaluaciones', icon: Icons.checklist_outlined, background: const Color(0xFFF1F5F4)),
      ]),
      const SizedBox(height: 18),
      Text(stats.latest == null ? 'Tu primer resultado está por llegar' : 'Último resultado: ${stats.latest!.percentage}%',
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
      const SizedBox(height: 10),
      LinearProgressIndicator(value: (stats.latest?.percentage ?? 0) / 100,
        semanticsLabel: stats.latest == null ? 'Aún sin evaluación' : 'Último resultado de ${lesson.name}'),
      const SizedBox(height: 12),
      Text(stats.best == null ? 'Mejor resultado: —' : 'Mejor resultado: ${stats.best}%'),
      if (delta != null) Text(delta == 0 ? 'Sin cambio respecto al intento anterior' :
        '${delta > 0 ? '+' : ''}$delta puntos porcentuales respecto al intento anterior',
        style: TextStyle(color: delta < 0 ? const Color(0xFF9B506C) : sea, fontWeight: FontWeight.w600)),
      const SizedBox(height: 16), Text(recommendation), const SizedBox(height: 18),
      Wrap(spacing: 10, runSpacing: 10, children: [
        FilledButton.icon(onPressed: () => widget.onPractice(lesson), icon: const Icon(Icons.play_arrow_rounded),
          label: Text(stats.latest == null ? 'Practicar' : 'Volver a practicar')),
        OutlinedButton(onPressed: () => widget.onLearn(lesson), child: const Text('Repasar pasos')),
      ]),
    ]);
  }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: widget.state, builder: (context, _) {
    final all = ProgressStats(widget.state.attempts.where((a) => !a.reviewOnly));
    final reviewCount = widget.state.attempts.where((a) => a.reviewOnly).length;
    final filtered = orderedAttempts(widget.state.attempts.where((a) => filter == 'all' || a.lesson == filter));
    final recent = filtered.reversed.take(6).toList().reversed.toList();
    final history = filtered.reversed.take(shown).toList();
    final reviewed = lessons.where((l) => widget.state.studied.contains(l.id)).length;
    return Align(alignment: Alignment.topCenter, child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1100), child: ListView(
        key: const PageStorageKey('progress-page'), padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 18 : 30), children: [
      const Tag('CADA PASO CUENTA', icon: Icons.insights_outlined),
      const SizedBox(height: 16), const Text('Mi progreso', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: navy)),
      const SizedBox(height: 8), Text('${widget.state.name.isEmpty ? 'Participante' : widget.state.name}, este es tu recorrido de aprendizaje.'),
      const SizedBox(height: 24),
      Container(padding: const EdgeInsets.all(26), decoration: BoxDecoration(color: navy, borderRadius: BorderRadius.circular(26)),
        child: LayoutBuilder(builder: (context, box) {
          final ring = SizedBox(width: 108, height: 108, child: Stack(alignment: Alignment.center, children: [
            SizedBox.expand(child: CircularProgressIndicator(value: reviewed / 2, strokeWidth: 9,
              color: const Color(0xFF97DDD0), backgroundColor: const Color(0xFF345466),
              semanticsLabel: '$reviewed de 2 módulos revisados')),
            ExcludeSemantics(child: Text('$reviewed/2', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: Colors.white))),
          ]));
          final copy = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Tu aprendizaje, a tu ritmo', style: TextStyle(fontSize: 24, height: 1.2, fontWeight: FontWeight.w800, color: Colors.white)),
            const SizedBox(height: 12), Text('$reviewed de 2 módulos revisados por completo.', style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 6), const Text('Cada intento es una oportunidad para aprender.', style: TextStyle(color: Color(0xFFC7E1DF))),
          ]);
          return box.maxWidth > 580 && MediaQuery.textScalerOf(context).scale(1) < 1.4 ?
            Row(children: [ring, const SizedBox(width: 28), Expanded(child: copy)]) :
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [ring, const SizedBox(height: 24), copy]);
        })),
      const SizedBox(height: 20),
      LayoutBuilder(builder: (context, box) {
        final columns = box.maxWidth > 650 && MediaQuery.textScalerOf(context).scale(1) < 1.4 ? 3 : 1;
        final width = (box.maxWidth - (columns - 1) * 14) / columns;
        return Wrap(spacing: 14, runSpacing: 14, children: [
          SizedBox(width: width, child: ProfileStat('${all.attempts.length}', 'Evaluaciones terminadas', Icons.checklist_outlined)),
          SizedBox(width: width, child: ProfileStat(all.average == null ? '—' : '${all.average}%', 'Promedio de tus intentos', Icons.insights_outlined)),
          SizedBox(width: width, child: ProfileStat(progressTime(all.seconds), 'Tiempo en prácticas y cuestionarios', Icons.timer_outlined)),
        ]);
      }),
      if (reviewCount > 0) Padding(padding: const EdgeInsets.only(top: 12), child: Text('$reviewCount repasos dirigidos guardados. El promedio y los resultados por módulo usan solo evaluaciones completas.')),
      if (widget.state.storageError != null) Padding(padding: const EdgeInsets.all(16), child: Text(widget.state.storageError!)),
      const SizedBox(height: 24), ModuleJourney(state: widget.state, onLearn: widget.onLearn, onPractice: widget.onPractice),
      const SizedBox(height: 26), const Text('Así vas en cada módulo', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: navy)),
      const SizedBox(height: 16),
      LayoutBuilder(builder: (context, box) => box.maxWidth > 740 && MediaQuery.textScalerOf(context).scale(1) < 1.4 ?
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: module(lessons[0])),
          const SizedBox(width: 20), Expanded(child: module(lessons[1]))]) : Column(children: lessons.map(module).toList())),
      if (all.attempts.isEmpty) panel('Tu primera práctica te espera', [
        const Text('Completa un escenario y su cuestionario. Aquí aparecerán tus resultados y lo que puedes repasar.'),
        const SizedBox(height: 16), FilledButton(onPressed: widget.onExplore, child: const Text('Explorar módulos'))]),
      if (widget.state.attempts.isNotEmpty) ...[
        const SizedBox(height: 12), const Text('Tus intentos', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: navy)),
        const SizedBox(height: 8), const Text('Filtra la evolución y el historial por escenario.'),
        const SizedBox(height: 14),
        Wrap(spacing: 10, runSpacing: 10, children: [for (final option in [('all', 'Todos'), ('rcp', 'RCP'), ('torcedura', 'Torceduras')])
          ChoiceChip(key: ValueKey('progress-filter-${option.$1}'), label: Text(option.$2), selected: filter == option.$1,
            onSelected: (_) => setState(() { filter = option.$1; shown = 10; }))]),
        const SizedBox(height: 20),
        if (filtered.isEmpty) panel('Aún sin intentos en este módulo', [
          const Text('Cuando completes su cuestionario podrás consultar aquí la evolución y el detalle.')])
        else ...[
          panel('Evolución de resultados', [
            const Text('Hasta seis intentos recientes, del más antiguo al más nuevo. Cada barra muestra el porcentaje de respuestas correctas.'),
            const SizedBox(height: 16),
            for (int i = 0; i < recent.length; i++) Padding(padding: const EdgeInsets.only(bottom: 18), child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${recent[i].lesson == 'rcp' ? 'RCP' : 'Torceduras'} · ${progressDate(recent[i].date)} · ${recent[i].percentage}%${recent[i].reviewOnly ? ' · Repaso dirigido' : ''}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8), LinearProgressIndicator(value: recent[i].percentage / 100, minHeight: 12,
                  color: recent[i].lesson == 'rcp' ? sea : const Color(0xFF9A6B32),
                  semanticsLabel: 'Intento ${i + 1}: ${recent[i].percentage}% de respuestas correctas'),
              ])),
          ]),
          panel('Historial de evaluaciones', [
            const Text('Toca un intento para ver el resultado y qué puedes repasar.'),
            const SizedBox(height: 12),
            for (final a in history) ListTile(
              key: ValueKey('progress-attempt-${widget.state.attempts.indexOf(a)}'),
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
              leading: CircleAvatar(backgroundColor: mint, child: Text('${a.percentage}%',
                textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: navy))),
              title: Text('${a.lesson == 'rcp' ? 'RCP' : 'Torceduras'}${a.reviewOnly ? ' · Repaso dirigido' : ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text('${a.correct}/${a.total} respuestas correctas\n${progressDate(a.date)}\n${progressTime(a.seconds)} · ${a.reviewOnly ? 'repaso de preguntas' : 'práctica y evaluación'}'),
              trailing: const Icon(Icons.chevron_right), onTap: () => details(a)),
            if (filtered.length > shown) OutlinedButton(onPressed: () => setState(() => shown += 10), child: const Text('Ver más intentos')),
          ]),
        ],
      ],
      const SizedBox(height: 12),
      const Text('Los datos se guardan en este dispositivo. Las calificaciones miden respuestas del cuestionario; no certifican habilidades físicas ni calidad de RCP.', style: TextStyle(fontSize: 12, height: 1.5)),
      const SizedBox(height: 24),
    ])));
  });
}
