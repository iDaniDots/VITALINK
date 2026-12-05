import 'package:flutter/material.dart';
import 'illustrations.dart';

class PracticeStep {
  const PracticeStep(this.title, this.imageIndex, this.icon, this.actions, this.check);
  final String title;
  final int imageIndex;
  final IconData icon;
  final List<String> actions;
  final String check;
}

const rcpPractice = [
  PracticeStep('Revisa si es seguro acercarte', 0, Icons.shield_outlined, [
    'Haz una pausa y mira alrededor antes de acercarte.',
    'Imagina que hay cables sueltos, tránsito o humo. Si hay un peligro, mantén distancia y pide ayuda.',
  ], 'Di qué revisarías antes de acercarte.'),
  PracticeStep('Comprueba si responde y respira', 0, Icons.visibility_outlined, [
    'En el escenario, toca suavemente el hombro y pregunta en voz alta: «¿Estás bien?».',
    'Observa si respira normalmente. Los jadeos aislados no cuentan como respiración normal.',
  ], 'En esta simulación, el adulto no responde y solo jadea. Pasa a pedir ayuda.'),
  PracticeStep('Pide ayuda y solicita un DEA', 1, Icons.phone_outlined, [
    'Ensaya cómo pedirías a alguien que llame al 911 y traiga un desfibrilador (DEA).',
    'Si estás solo en el escenario, imagina que llamas con el altavoz activo. Da la ubicación y di que el adulto no responde ni respira normalmente.',
    'Sigue las instrucciones de quien atiende la llamada.',
  ], 'Repite el mensaje con tu ubicación y lo que observaste. No marques al 911 durante el ensayo.'),
  PracticeStep('Ubica las manos y prepara tu postura', 2, Icons.pan_tool_outlined, [
    'En un maniquí de RCP, ensaya con el cuerpo boca arriba sobre una superficie firme y plana.',
    'Arrodíllate a un lado. Coloca la base de una mano en el centro del pecho y la otra encima.',
    'Mantén los brazos rectos y los hombros sobre las manos.',
  ], 'Señala el centro del pecho. La imagen es de apoyo; practica la técnica con un maniquí adecuado y supervisión.'),
  PracticeStep('Ensaya un ritmo constante', 2, Icons.monitor_heart_outlined, [
    'En el maniquí de entrenamiento, presiona con firmeza y deja que el pecho vuelva a su posición entre compresiones.',
    'El ritmo de referencia para adultos es de 100 a 120 compresiones por minuto.',
    'En VITALINK, practica el ritmo con el botón o con el sensor del muñeco.',
  ], 'Haz varios toques seguidos. El contador indica ritmo; no comprueba fuerza, profundidad ni postura.'),
  PracticeStep('Cuando llegue el desfibrilador', 1, Icons.bolt_outlined, [
    'En el escenario, usa el DEA en cuanto esté disponible y sigue sus instrucciones de voz.',
    'Durante el análisis y si indica una descarga, nadie debe tocar a la persona.',
    'Retoma las compresiones cuando el equipo lo indique y sigue las instrucciones de emergencia.',
  ], 'Explica cuándo te apartarías y cuándo volverías a comprimir.'),
];

const anklePractice = [
  PracticeStep('Detén la actividad', 0, Icons.pause_circle_outline, [
    'Imagina que alguien se torció el tobillo al caminar. Pídele que se detenga y ayúdalo a quedarse en una posición cómoda.',
    'Evita que se apoye para probar si puede caminar. No gires el pie para intentar acomodarlo.',
  ], 'Señala el tobillo del muñeco sin forzarlo.'),
  PracticeStep('Revisa si necesita atención', 3, Icons.medical_services_outlined, [
    'En el escenario, pregunta si siente dolor intenso o creciente. Si no puede apoyar o hay mucha hinchazón, necesita valoración.',
    'Si el tobillo está deformado, el pie se adormece, se enfría o cambia a un color azulado, busca atención urgente.',
  ], 'Si hay una señal de alarma, detén el ensayo de vendaje y explica cómo pedirías ayuda.'),
  PracticeStep('Protege el tobillo', 1, Icons.shield_outlined, [
    'Apoya la pierna del muñeco en una base estable y deja el pie en una posición cómoda.',
    'Acomoda el material antes de comenzar. Evita mover el tobillo de un lado a otro.',
  ], 'Comprueba que el apoyo no obligue al tobillo a doblarse.'),
  PracticeStep('Prepara el frío envuelto', 2, Icons.ac_unit, [
    'Envuelve una compresa fría en una tela y muestra dónde iría sobre el tobillo.',
    'En el escenario de una lesión leve, usa el frío hasta 20 minutos por aplicación. La tela debe quedar entre la compresa y la piel.',
  ], 'En el muñeco basta con mostrar cómo queda la tela; no necesitas esperar los 20 minutos.'),
  PracticeStep('Ensaya el vendaje con supervisión', 4, Icons.healing_outlined, [
    'Coloca la venda alrededor del tobillo del muñeco siguiendo la demostración de tu instructor.',
    'Extiéndela sin pliegues grandes ni tirones. En una persona, una venda no debe causar adormecimiento ni cambios de color.',
  ], 'Pide a tu instructor que revise la colocación. Las barras solo muestran cambios del muñeco.'),
  PracticeStep('Apoya la pierna en alto', 2, Icons.arrow_upward, [
    'Para ensayar la elevación, coloca un cojín debajo de la pierna y ajusta el apoyo sin torcer el pie.',
    'Observa que la pierna quede estable y el tobillo no cuelgue.',
  ], 'Explica qué harías si el dolor aumenta o aparece una señal de alarma.'),
  PracticeStep('Observa la respuesta del muñeco', 4, Icons.bar_chart, [
    'Si tienes el muñeco conectado, mira sus barras mientras ensayas. Compara lo que ves en reposo con un cambio suave.',
    'Si elegiste explorar con botones, prueba un movimiento de ejemplo y luego vuelve a la posición estable.',
  ], 'Describe qué cambió. La app no determina si una venda está bien ajustada.'),
];

class PracticeGuide extends StatelessWidget {
  const PracticeGuide({super.key, required this.lessonId, required this.index,
    this.withDoll = false, required this.reviewed, required this.canMark, required this.onMark, required this.onMove});
  final String lessonId;
  final int index;
  final bool withDoll;
  final Set<int> reviewed;
  final bool canMark;
  final VoidCallback onMark;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final isRcp = lessonId == 'rcp';
    final steps = isRcp ? rcpPractice : anklePractice;
    final step = steps[index];
    final picture = switch ((lessonId, index)) {
      ('rcp', 1) => const LessonIllustration('practica_rcp_respuesta',
        'Venadito toca el hombro del muñeco para comprobar si responde.'),
      ('rcp', 4) => const LessonIllustration('practica_rcp_simulador',
        'Venadito practica el ritmo con el botón de la tableta.'),
      ('rcp', 5) => const LessonIllustration('practica_rcp_dea',
        'Venadito y Búho escuchan al DEA de práctica sin tocar al muñeco.'),
      ('torcedura', 4) => const LessonIllustration('practica_tobillo_vendaje',
        'Venadito ensaya el vendaje en el muñeco mientras Búho lo supervisa.'),
      ('torcedura', 5) => const LessonIllustration('practica_tobillo_elevacion',
        'Un cojín sostiene la pierna y el tobillo del muñeco.'),
      _ => lessonIllustrations[lessonId]![step.imageIndex],
    };
    final colors = Theme.of(context).colorScheme;
    return Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Paso ${index + 1} de ${steps.length} · ${reviewed.length} revisados',
          style: TextStyle(fontWeight: FontWeight.w700, color: colors.primary)),
        const SizedBox(height: 10),
        LinearProgressIndicator(value: reviewed.length / steps.length,
          semanticsLabel: 'Pasos revisados'),
        const SizedBox(height: 16),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(step.icon, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(child: Text(step.title, style: Theme.of(context).textTheme.titleLarge)),
        ]),
        const SizedBox(height: 12),
        StepIllustration(illustration: picture),
        const SizedBox(height: 18),
        const Text('Qué hacer', style: TextStyle(fontWeight: FontWeight.w700)),
        for (final action in step.actions.indexed) Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${action.$1 + 1}. ', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(width: 6), Expanded(child: Text(action.$2)),
          ])),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(14)),
          child: Padding(padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Ponlo en práctica', style: TextStyle(color: colors.onSecondaryContainer,
                fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(withDoll && isRcp && index == 4
                ? 'Presiona y suelta el sensor del pecho varias veces. El contador no comprueba fuerza, profundidad ni postura.'
                : step.check, style: TextStyle(color: colors.onSecondaryContainer)),
            ]))),
        const SizedBox(height: 14),
        OutlinedButton(onPressed: !canMark || reviewed.contains(index) ? null : onMark,
          child: Text(reviewed.contains(index) ? 'Paso revisado' : 'Marcar paso como revisado')),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 8, children: [
          if (index > 0) TextButton(onPressed: () => onMove(index - 1), child: const Text('Anterior')),
          if (index + 1 < steps.length)
            FilledButton(onPressed: () => onMove(index + 1), child: const Text('Siguiente paso')),
        ]),
      ],
    )));
  }
}
