import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBuscarServicos extends Mock implements BuscarServicosUseCase {}

const _tipo = TipoServico(
  id: 't',
  usuarioId: 'u',
  nome: 'UTI',
  valorServico: 100,
);

Servico _s({
  required DateTime data,
  StatusServico status = StatusServico.pendente,
  DateTime? competencia,
}) => Servico(
  id: 'x',
  usuarioId: 'u',
  tipo: _tipo,
  data: data,
  valorHora: 100,
  quantidade: 1,
  valorRecebidoReal: 0,
  status: status,
  mesCompetencia: competencia,
);

void main() {
  group('Servico.foiRecebido', () {
    test('PAGO e PAGO_PARCIAL contam como recebido', () {
      expect(
        _s(data: DateTime(2026, 11), status: StatusServico.pago).foiRecebido,
        isTrue,
      );
      expect(
        _s(
          data: DateTime(2026, 11),
          status: StatusServico.pagoParcial,
        ).foiRecebido,
        isTrue,
      );
    });

    test('pendente, atrasado, divergente e cancelado não contam', () {
      for (final status in [
        StatusServico.pendente,
        StatusServico.atrasado,
        StatusServico.divergente,
        StatusServico.cancelado,
      ]) {
        expect(
          _s(data: DateTime(2026, 11), status: status).foiRecebido,
          isFalse,
        );
      }
    });
  });

  group('Servico.mesReferencia / pertenceAoMes', () {
    test('sem competência, vale o mês da data do plantão', () {
      final s = _s(data: DateTime(2026, 11, 30));

      expect(s.mesReferencia, DateTime(2026, 11));
      expect(s.pertenceAoMes(DateTime(2026, 11)), isTrue);
      expect(s.pertenceAoMes(DateTime(2026, 12)), isFalse);
    });

    test('com competência, ela prevalece sobre a data (um único mês)', () {
      final s = _s(
        data: DateTime(2026, 10, 28),
        competencia: DateTime(2026, 11, 1),
      );

      expect(s.pertenceAoMes(DateTime(2026, 11)), isTrue);
      expect(s.pertenceAoMes(DateTime(2026, 10)), isFalse);
    });

    test('mesmo mês em anos diferentes não se confunde', () {
      final s = _s(data: DateTime(2025, 11, 10));

      expect(s.pertenceAoMes(DateTime(2026, 11)), isFalse);
    });
  });

  group('ObterPlantoesMensaisUseCase', () {
    test('cada plantão aparece em um só mês (competência vs data)', () async {
      final buscar = MockBuscarServicos();
      final trabalhadoEmOutubroCompetenciaNov = _s(
        data: DateTime(2026, 10, 28),
        competencia: DateTime(2026, 11, 1),
      );
      final dezembroSemCompetencia = _s(data: DateTime(2026, 12, 2));
      when(() => buscar('u')).thenAnswer(
        (_) async => [
          trabalhadoEmOutubroCompetenciaNov,
          dezembroSemCompetencia,
        ],
      );
      final useCase = ObterPlantoesMensaisUseCase(buscar);

      final outubro = await useCase('u', mesReferencia: DateTime(2026, 10));
      final novembro = await useCase('u', mesReferencia: DateTime(2026, 11));
      final dezembro = await useCase('u', mesReferencia: DateTime(2026, 12));

      expect(outubro, isEmpty);
      expect(novembro, [trabalhadoEmOutubroCompetenciaNov]);
      expect(dezembro, [dezembroSemCompetencia]);
    });
  });
}
