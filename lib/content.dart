class Question {
  const Question(this.prompt, this.options, this.correct, this.explanation);
  final String prompt;
  final List<String> options;
  final int correct;
  final String explanation;
}

class Lesson {
  const Lesson({required this.id, required this.name, required this.subtitle,
    required this.blocks, required this.questions, required this.source});
  final String id, name, subtitle, source;
  final List<(String, String)> blocks;
  final List<Question> questions;
}

const lessons = [
  Lesson(id: 'rcp', name: 'RCP', subtitle: 'Decisiones iniciales y ritmo de práctica',
    source: 'American Red Cross · Hands-Only CPR for Adults\nhttps://www.redcross.org/take-a-class/cpr/performing-cpr/hands-only-cpr',
    blocks: [
      ('Alcance', 'Introducción a RCP solo con manos para adultos. No cubre atención pediátrica, ahogamiento ni todas las causas de paro.'),
      ('Reconocer y pedir ayuda', 'En el escenario, comprueba la seguridad, la respuesta y la respiración normal. Ante un adulto que no responde y no respira normalmente, solicita ayuda al 911 y un DEA; sigue las indicaciones del operador.'),
      ('Práctica en el muñeco', 'El contenido de referencia indica 100–120 compresiones por minuto, sobre una superficie firme, permitiendo que el pecho se recupere. Aquí solo se ensaya el ritmo: tocar un botón no demuestra calidad de RCP.'),
      ('Qué puede medir el prototipo', 'Un FSR permite detectar eventos de presión tras ajustar umbrales. No mide directamente profundidad, posición de manos ni recuperación completa del pecho. El muñeco de trapo es un prototipo académico.'),
    ], questions: [
      Question('Antes de acercarte, ¿qué debes comprobar?', ['Que el lugar sea seguro', 'Que el teléfono grabe', 'El nombre de la persona'], 0, 'La seguridad del lugar se revisa antes de acercarse.'),
      Question('Un adulto no responde y no respira normalmente. ¿Qué acción corresponde?', ['Esperar a que despierte', 'Pedir ayuda al 911 y solicitar un DEA', 'Darle agua'], 1, 'Activa la ayuda de emergencia y solicita un DEA. Sigue las instrucciones del operador.'),
      Question('¿Qué ritmo describe el material de RCP para adultos?', ['40–60 por minuto', '100–120 por minuto', 'Tan rápido como sea posible'], 1, 'La referencia utiliza 100–120 compresiones por minuto.'),
      Question('¿Qué demuestra el contador del prototipo?', ['Que toda la técnica es correcta', 'La profundidad clínica de cada compresión', 'Los eventos de presión detectados'], 2, 'Contar eventos no verifica toda la técnica ni la profundidad.'),
    ]),
  Lesson(id: 'torcedura', name: 'Torceduras', subtitle: 'Proteger y reconocer cuándo buscar atención',
    source: 'NHS · Sprains and strains\nhttps://www.nhs.uk/conditions/sprains-and-strains/',
    blocks: [
      ('Alcance', 'Una lesión de tobillo puede necesitar valoración para descartar fractura. Este módulo practica decisiones iniciales y no establece un diagnóstico.'),
      ('Proteger', 'Interrumpe la actividad y protege la zona. No fuerces ni gires la articulación para intentar acomodarla.'),
      ('Apoyo inicial', 'El material consultado describe protección, reposo inicial, frío envuelto, compresión y elevación. No apliques hielo directamente sobre la piel; evita masajes y calor al inicio.'),
      ('Buscar atención', 'Dolor intenso o creciente, hinchazón importante o incapacidad para apoyar requieren valoración. Deformidad, pérdida de sensibilidad o pie frío o azulado necesitan atención urgente.'),
      ('Práctica en el muñeco', 'El sensor de flexión puede registrar cambios de postura. No reconoce una lesión ni confirma que una venda esté correctamente colocada. No fuerces el sensor ni el tobillo.'),
    ], questions: [
      Question('Una persona se lastima el tobillo durante una actividad. ¿Qué haces primero?', ['Forzar el tobillo para acomodarlo', 'Detener la actividad y proteger la zona', 'Pedir que siga caminando'], 1, 'Detener la actividad y proteger la zona evita forzar la lesión.'),
      Question('En el material, ¿cómo se aplica el frío?', ['Directamente sobre la piel', 'Con agua hirviendo después', 'Envuelto en una tela'], 2, 'La barrera de tela evita el contacto directo del hielo con la piel.'),
      Question('¿Qué situación requiere valoración médica?', ['No puede apoyar y tiene dolor intenso', 'El sensor no tiene batería', 'Terminó el ejercicio sin molestias'], 0, 'El dolor intenso y no poder apoyar requieren valoración; no asumas que es una lesión leve.'),
      Question('¿Qué informa un sensor de flexión en el muñeco?', ['El grado de lesión de una persona', 'Cambios de flexión del componente', 'Que el vendaje es correcto'], 1, 'Mide cambios del componente, no el diagnóstico ni la calidad del vendaje.'),
    ]),
];
