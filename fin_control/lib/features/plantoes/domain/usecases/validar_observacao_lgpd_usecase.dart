/// UseCase responsável por garantir a conformidade com a LGPD (Lei Geral de Proteção de Dados)
/// nas anotações operacionais de plantões médicos, detectando e alertando sobre dados sensíveis de terceiros/pacientes.
class ValidarObservacaoLgpdUseCase {
  const ValidarObservacaoLgpdUseCase();

  /// Valida se o texto de observação contém padrões típicos de identificação de pacientes.
  /// Retorna uma mensagem de aviso/erro caso encontre violações ou `null` se estiver conforme.
  String? call(String? observacao) {
    if (observacao == null || observacao.trim().isEmpty) {
      return null;
    }

    final texto = observacao.trim();

    // 1. Padrão de CPF (com ou sem pontuação)
    final regexCpf = RegExp(r'\b\d{3}\.?\d{3}\.?\d{3}-?\d{2}\b');
    if (regexCpf.hasMatch(texto)) {
      return 'Atenção LGPD: Foi detectado um padrão de CPF nas observações. Não é permitido armazenar dados identificadores de pacientes.';
    }

    // 2. Padrão de menção explícita a prontuário/paciente
    final regexProntuario = RegExp(
      r'(prontu[aá]rio|paciente\s+nome|leito\s+\d+\s+paciente)',
      caseSensitive: false,
    );
    if (regexProntuario.hasMatch(texto)) {
      return 'Atenção LGPD: Evite registrar referências diretas a pacientes nas anotações do plantão.';
    }

    return null;
  }
}
