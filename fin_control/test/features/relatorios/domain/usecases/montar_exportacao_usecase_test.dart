import 'dart:async';

import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/usecases/montar_exportacao_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockServicos extends Mock implements IServicoRepository {}

class _MockRecebimentos extends Mock implements IRecebimentoRepository {}

class _MockDespesas extends Mock implements IDespesaRepository {}

final _plantao = Servico(
  id: 'A',
  usuarioId: 'u1',
  tipo: const TipoServico(
    id: 'uti',
    usuarioId: 'u1',
    nome: 'UTI Walfredo 12h',
    valorServico: 1500,
  ),
  data: DateTime(2026, 10, 5),
  valorHora: 125,
  quantidade: 12,
  valorRecebidoReal: 1500,
  status: StatusServico.pago,
);

final _recebimento = Recebimento(
  id: 'r1',
  servicoId: 'A',
  valorRecebido: 1500,
  dataPagamento: DateTime(2026, 10, 20),
  competencia: DateTime(2026, 10),
);

final _despesa = Despesa(
  id: 'd1',
  usuarioId: 'u1',
  categoria: const CategoriaDespesa(id: 'c1', nome: 'Combustível'),
  descricao: 'Gasolina',
  valor: 200,
  data: DateTime(2026, 10, 3),
);

FiltroExportacao _filtro(
  TipoRelatorio relatorio, {
  DateTime? de,
  DateTime? ate,
  Map<String, String> servicos = const {},
}) => FiltroExportacao(
  relatorio: relatorio,
  mesInicial: de ?? DateTime(2026, 10),
  mesFinal: ate ?? de ?? DateTime(2026, 10),
  formato: FormatoArquivo.xlsx,
  servicos: servicos,
);

void main() {
  late _MockServicos servicos;
  late _MockRecebimentos recebimentos;
  late _MockDespesas despesas;
  late MontarExportacaoUseCase useCase;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    servicos = _MockServicos();
    recebimentos = _MockRecebimentos();
    despesas = _MockDespesas();
    useCase = MontarExportacaoUseCase(
      servicos,
      recebimentos,
      despesas,
      agora: () => DateTime(2026, 11, 14, 9, 5),
    );
    when(
      () => servicos.buscarPorUsuario('u1'),
    ).thenAnswer((_) async => [_plantao]);
    when(
      () => recebimentos.listarPorCompetencia('u1', any()),
    ).thenAnswer((_) async => [_recebimento]);
    when(
      () => despesas.buscarPorUsuario('u1'),
    ).thenAnswer((_) async => [_despesa]);
  });

  group('Busca só o que cada relatório usa', () {
    test('Plantões: só plantões', () async {
      final p = await useCase(
        usuarioId: 'u1',
        filtro: _filtro(TipoRelatorio.plantoes),
      );

      expect(p.tabelas.single.nome, 'Plantões');
      verify(() => servicos.buscarPorUsuario('u1')).called(1);
      verifyNever(() => recebimentos.listarPorCompetencia(any(), any()));
      verifyNever(() => despesas.buscarPorUsuario(any()));
    });

    test('Pagamentos: plantões + pagamentos de cada mês', () async {
      final p = await useCase(
        usuarioId: 'u1',
        filtro: _filtro(
          TipoRelatorio.pagamentos,
          de: DateTime(2026, 11),
          ate: DateTime(2027, 1),
        ),
      );

      expect(p.tabelas.single.nome, 'Pagamentos');
      verify(() => servicos.buscarPorUsuario('u1')).called(1);
      for (final mes in [
        DateTime(2026, 11),
        DateTime(2026, 12),
        DateTime(2027),
      ]) {
        verify(() => recebimentos.listarPorCompetencia('u1', mes)).called(1);
      }
      verifyNever(() => despesas.buscarPorUsuario(any()));
    });

    test('Despesas: só despesas', () async {
      final p = await useCase(
        usuarioId: 'u1',
        filtro: _filtro(TipoRelatorio.despesas),
      );

      expect(p.tabelas.single.nome, 'Despesas');
      expect(p.tabelas.single.linhas, hasLength(1));
      verifyNever(() => servicos.buscarPorUsuario(any()));
      verifyNever(() => recebimentos.listarPorCompetencia(any(), any()));
    });

    test('Balanço: os três, e o saldo do mês sai certo', () async {
      final p = await useCase(
        usuarioId: 'u1',
        filtro: _filtro(TipoRelatorio.balanco),
      );

      expect(p.tabelas.single.nome, 'Balanço');
      expect(p.nomeArquivo, 'fincontrol_balanco_2026-10.xlsx');
      verify(() => servicos.buscarPorUsuario('u1')).called(1);
      verify(
        () => recebimentos.listarPorCompetencia('u1', DateTime(2026, 10)),
      ).called(1);
      verify(() => despesas.buscarPorUsuario('u1')).called(1);
    });
  });

  group('Paralelismo (spec, seção 9)', () {
    test(
      'as buscas dos meses saem juntas, antes de qualquer resposta',
      () async {
        final pendentes = <Completer<List<Recebimento>>>[];
        when(() => recebimentos.listarPorCompetencia('u1', any())).thenAnswer((
          _,
        ) {
          final c = Completer<List<Recebimento>>();
          pendentes.add(c);
          return c.future;
        });

        final resultado = useCase(
          usuarioId: 'u1',
          filtro: _filtro(
            TipoRelatorio.pagamentos,
            de: DateTime(2026, 10),
            ate: DateTime(2026, 12),
          ),
        );
        await Future<void>.delayed(Duration.zero);

        expect(
          pendentes,
          hasLength(3),
          reason: 'os 3 meses pedidos de uma vez',
        );
        for (final c in pendentes) {
          c.complete(const []);
        }
        expect((await resultado).tabelas.single.linhas, isEmpty);
      },
    );

    test('falha num mês: o erro original sobe, sem planilha', () async {
      final falha = Exception('sem rede');
      when(
        () => recebimentos.listarPorCompetencia('u1', DateTime(2026, 11)),
      ).thenThrow(falha);

      await expectLater(
        useCase(
          usuarioId: 'u1',
          filtro: _filtro(
            TipoRelatorio.pagamentos,
            de: DateTime(2026, 10),
            ate: DateTime(2026, 12),
          ),
        ),
        throwsA(same(falha)),
      );
    });

    test('falha nas despesas do Balanço: o erro original sobe', () async {
      final falha = Exception('timeout');
      when(() => despesas.buscarPorUsuario('u1')).thenThrow(falha);

      await expectLater(
        useCase(usuarioId: 'u1', filtro: _filtro(TipoRelatorio.balanco)),
        throwsA(same(falha)),
      );
    });
  });

  group('Pior caso', () {
    test('filtro inválido: erro claro e nenhuma busca', () async {
      await expectLater(
        useCase(
          usuarioId: 'u1',
          filtro: _filtro(
            TipoRelatorio.plantoes,
            de: DateTime(2026, 10),
            ate: DateTime(2026, 9),
          ),
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'mensagem',
            'Exception: O mês final não pode ser antes do inicial.',
          ),
        ),
      );
      verifyNever(() => servicos.buscarPorUsuario(any()));
    });
  });

  group('Fatia 3', () {
    test('Por serviço: só plantões', () async {
      final p = await useCase(
        usuarioId: 'u1',
        filtro: _filtro(TipoRelatorio.porServico),
      );

      expect(p.tabelas.single.nome, 'Por serviço');
      expect(p.tabelas.single.linhas.single.first.toString(), contains('UTI'));
      verifyNever(() => recebimentos.listarPorCompetencia(any(), any()));
      verifyNever(() => despesas.buscarPorUsuario(any()));
    });

    test('Completo: as 5 abas na ordem da spec, uma busca de cada', () async {
      final p = await useCase(
        usuarioId: 'u1',
        filtro: FiltroExportacao(
          relatorio: TipoRelatorio.completo,
          mesInicial: DateTime(2026, 10),
          mesFinal: DateTime(2026, 10),
          formato: FormatoArquivo.xlsx,
        ),
      );

      expect(p.tabelas.map((t) => t.nome), [
        'Balanço',
        'Plantões',
        'Pagamentos',
        'Por serviço',
        'Despesas',
      ]);
      expect(p.nomeArquivo, 'fincontrol_completo_2026-10.xlsx');
      expect(p.rodape.first, 'Fin-Control · Completo · out/2026');
      verify(() => servicos.buscarPorUsuario('u1')).called(1);
      verify(
        () => recebimentos.listarPorCompetencia('u1', DateTime(2026, 10)),
      ).called(1);
      verify(() => despesas.buscarPorUsuario('u1')).called(1);
    });

    test('Completo em CSV é recusado antes de buscar', () async {
      await expectLater(
        useCase(
          usuarioId: 'u1',
          filtro: FiltroExportacao(
            relatorio: TipoRelatorio.completo,
            mesInicial: DateTime(2026, 10),
            mesFinal: DateTime(2026, 10),
            formato: FormatoArquivo.csv,
          ),
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => servicos.buscarPorUsuario(any()));
    });
  });

  test('rodapé com os filtros do relatório', () async {
    final p = await useCase(
      usuarioId: 'u1',
      filtro: _filtro(
        TipoRelatorio.plantoes,
        servicos: {'uti': 'UTI Walfredo 12h'},
      ),
    );
    expect(p.rodape, [
      'Fin-Control · Plantões · out/2026 · Serviços: UTI Walfredo 12h · Status: Todos',
      'Gerado em 14/11/2026 09:05',
    ]);
  });
}
