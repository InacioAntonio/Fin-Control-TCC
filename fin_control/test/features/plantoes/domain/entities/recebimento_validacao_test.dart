import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';

/// RN-02 da spec: erros por campo, para o formulário mostrar inline.
void main() {
  Map<String, String> valida({
    double valor = 0,
    double glosa = 0,
    SituacaoGlosa? situacao,
    String? motivo,
  }) => validarRecebimento(
    valorRecebido: valor,
    valorGlosa: glosa,
    situacaoGlosa: situacao,
    motivoGlosa: motivo,
  );

  test('valor e glosa zerados → erro em valor', () {
    expect(valida().keys, contains('valor'));
  });

  test('só valor recebido é válido', () {
    expect(valida(valor: 100), isEmpty);
  });

  test('só glosa reconhecida é válida', () {
    expect(valida(glosa: 100, situacao: SituacaoGlosa.reconhecida), isEmpty);
  });

  test('glosa sem situação → erro em situacao', () {
    expect(valida(valor: 800, glosa: 100).keys, contains('situacao'));
  });

  test('contestada sem motivo → erro em motivo', () {
    final e = valida(
      valor: 800,
      glosa: 100,
      situacao: SituacaoGlosa.contestada,
      motivo: '  ',
    );
    expect(e.keys, contains('motivo'));
  });

  test('contestada com motivo é válida', () {
    expect(
      valida(
        valor: 800,
        glosa: 100,
        situacao: SituacaoGlosa.contestada,
        motivo: 'hora extra não paga',
      ),
      isEmpty,
    );
  });

  test('valores negativos → erro', () {
    expect(valida(valor: -1).keys, contains('valor'));
    expect(
      valida(valor: 10, glosa: -5, situacao: SituacaoGlosa.reconhecida).keys,
      contains('glosa'),
    );
  });
}
