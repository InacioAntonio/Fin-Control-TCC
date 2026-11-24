import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/usecases/validar_observacao_lgpd_usecase.dart';

void main() {
  late ValidarObservacaoLgpdUseCase useCase;

  setUp(() {
    useCase = const ValidarObservacaoLgpdUseCase();
  });

  group('ValidarObservacaoLgpdUseCase', () {
    test('retorna null para observacoes operacionais validas', () {
      expect(useCase('Cobertura de colega Dr. João, setor UTI 2'), isNull);
      expect(useCase('Troca de plantão diurno'), isNull);
      expect(useCase(''), isNull);
      expect(useCase(null), isNull);
    });

    test('alerta ao detectar formato de CPF com pontuacao', () {
      final res = useCase('Intercorrência no leito 4 com CPF 123.456.789-00');
      expect(res, isNotNull);
      expect(res, contains('Atenção LGPD'));
    });

    test('alerta ao detectar formato de CPF sem pontuacao', () {
      final res = useCase('Paciente 12345678900 transferido');
      expect(res, isNotNull);
      expect(res, contains('Atenção LGPD'));
    });

    test('alerta ao detectar menção a prontuário', () {
      final res = useCase('Prontuário 99482 atendido com hora extra');
      expect(res, isNotNull);
      expect(res, contains('Atenção LGPD'));
    });
  });
}
