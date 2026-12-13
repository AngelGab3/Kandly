enum SessionStep {
  question,
  confidence,
  answer,
  result;

  String get stepIndicatorLabel => switch (this) {
        SessionStep.question => 'Paso 1 de 4 · Pregunta',
        SessionStep.confidence => 'Paso 2 de 4 · Confianza',
        SessionStep.answer => 'Paso 3 de 4 · Responder',
        SessionStep.result => 'Paso 4 de 4 · Resultado',
      };
}

enum AnswerInputMode { pencil, voice, text }
