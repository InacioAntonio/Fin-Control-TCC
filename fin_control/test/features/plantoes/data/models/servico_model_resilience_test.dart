import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/data/models/servico_model.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

void main() {
  group('ServicoModel Resilience & Mapping', () {
    test(
      'deve desserializar com sucesso mesmo se tipo for nulo (fallback resiliente)',
      () {
        final json = {
          'id': 'serv-123',
          'usuario_id': 'user-1',
          'tipo_servico_id': 'tipo-999',
          'tipo': null,
          // Data de hoje: pendente há mais de 30 dias viraria ATRASADO.
          'data': DateTime.now().toUtc().toIso8601String(),
          'valor_hora': 150.0,
          'quantidade': 12.0,
          'valor_recebido_real': null,
          'glosa': null,
          'status': 'PENDENTE',
          'tipo_plantao': null,
          'origem_plantao': null,
        };

        final model = ServicoModel.fromJson(json);

        expect(model.id, 'serv-123');
        expect(model.usuarioId, 'user-1');
        expect(model.tipo.id, 'tipo-999');
        expect(model.tipo.nome, 'Serviço');
        expect(model.valorHora, 150.0);
        expect(model.quantidade, 12.0);
        expect(model.valorRecebidoReal, 0.0);
        expect(model.glosa, 0.0);
        expect(model.status, StatusServico.pendente);
      },
    );

    test(
      'deve fazer parse correto de datas com timezone ISO-8601 (UTC e offset)',
      () {
        final jsonUtc = {
          'id': 'serv-utc',
          'usuario_id': 'user-1',
          'tipo': {
            'id': 'tipo-1',
            'usuario_id': 'user-1',
            'nome': 'Plantão Noturno',
            'valor_servico': 200.0,
          },
          'data': '2026-06-01T00:00:00.000Z',
          'valor_hora': 200.0,
          'quantidade': 12.0,
          'status': 'PENDENTE',
          'mes_competencia': '2026-06-01T00:00:00.000Z',
        };

        final model = ServicoModel.fromJson(jsonUtc);

        expect(model.data.isUtc, isTrue);
        // toLocal garante compatibilidade com o mês de competência local
        expect(model.data.toLocal().month, anyOf([5, 6]));
        expect(model.mesCompetencia, isNotNull);
      },
    );

    test(
      'deve tratar valores numéricos inteiros para campos double e defaults de retenções',
      () {
        final json = {
          'id': 'serv-num',
          'usuario_id': 'user-1',
          'tipo': {
            'id': 'tipo-1',
            'usuario_id': 'user-1',
            'nome': 'Plantão',
            'valor_servico': 100, // int
          },
          'data': '2026-06-15T08:00:00.000',
          'valor_hora': 100, // int em vez de double
          'quantidade': 12, // int em vez de double
          'status': 'PAGO',
          'retencao_iss': null,
          'retencao_ir': null,
        };

        final model = ServicoModel.fromJson(json);

        expect(model.valorHora, 100.0);
        expect(model.quantidade, 12.0);
        expect(model.retencaoIss, 0.0);
        expect(model.retencaoIr, 0.0);
        expect(model.status, StatusServico.pago);
      },
    );
  });
}
