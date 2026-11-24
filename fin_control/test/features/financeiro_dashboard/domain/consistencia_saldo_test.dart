import 'package:fin_control/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/usecases/listar_despesas_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/buscar_dashboard_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:fin_control/features/relatorios/domain/entities/comparativo_mensal_entity.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_despesas_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_plantoes_usecase.dart';
import '../../../helpers/recebimentos_de_teste.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBuscarServicos extends Mock implements BuscarServicosUseCase {}

class MockListarDespesas extends Mock implements ListarDespesasUseCase {}

class MockDashboardRepo extends Mock
    implements IFinanceiroDashboardRepository {}

class MockServicoRepo extends Mock implements IServicoRepository {}

/// Contrato de consistência (ADR-0005): com os MESMOS dados, Home, Financeiro,
/// Relatórios e metas devem enxergar exatamente o mesmo saldo.
void main() {
  const usuarioId = 'u1';
  final novembro = DateTime(2026, 11);

  const tipo = TipoServico(
    id: 't1',
    usuarioId: usuarioId,
    nome: 'UTI Adulto',
    valorServico: 100,
  );
  const categoria = CategoriaDespesa(
    id: 'c1',
    usuarioId: usuarioId,
    nome: 'Alimentação',
  );

  Servico plantao(
    String id, {
    required DateTime data,
    required StatusServico status,
    double recebido = 0,
    DateTime? competencia,
  }) => Servico(
    id: id,
    usuarioId: usuarioId,
    tipo: tipo,
    data: data,
    valorHora: 100,
    quantidade: 10, // esperado = R$ 1.000
    valorRecebidoReal: recebido,
    status: status,
    mesCompetencia: competencia,
  );

  Despesa despesa(String id, double valor, DateTime data) => Despesa(
    id: id,
    usuarioId: usuarioId,
    categoria: categoria,
    descricao: id,
    valor: valor,
    data: data,
  );

  // Recebido de novembro = 1000 (pago) + 600 (parcial) + 500 (competência) = 2100.
  final plantoes = [
    plantao(
      'pago',
      data: DateTime(2026, 11, 3),
      status: StatusServico.pago,
      recebido: 1000,
    ),
    // O caso que causava a divergência Home × Financeiro: PAGO_PARCIAL.
    plantao(
      'parcial',
      data: DateTime(2026, 11, 10),
      status: StatusServico.pagoParcial,
      recebido: 600,
    ),
    // Trabalhado em outubro, mas com competência em novembro: conta em novembro.
    plantao(
      'competencia-nov',
      data: DateTime(2026, 10, 28),
      status: StatusServico.pagoParcial,
      recebido: 500,
      competencia: DateTime(2026, 11, 1),
    ),
    // Trabalhado em novembro, mas com competência em dezembro: NÃO conta.
    plantao(
      'competencia-dez',
      data: DateTime(2026, 11, 5),
      status: StatusServico.pagoParcial,
      recebido: 400,
      competencia: DateTime(2026, 12, 1),
    ),
    plantao(
      'pendente',
      data: DateTime(2026, 11, 12),
      status: StatusServico.pendente,
    ),
    plantao(
      'cancelado',
      data: DateTime(2026, 11, 15),
      status: StatusServico.cancelado,
    ),
  ];
  final despesas = [
    despesa('d1', 150, DateTime(2026, 11, 4)),
    despesa('d2', 50, DateTime(2026, 11, 20)),
    despesa('fora-do-mes', 999, DateTime(2026, 10, 30)),
  ];

  const recebidoEsperado = 2100.0;
  const despesasEsperadas = 200.0;
  const saldoEsperado = 1900.0;

  late ObterPlantoesMensaisUseCase obterPlantoes;
  late ObterDespesasMensaisUseCase obterDespesas;
  late MockDashboardRepo repo;
  late ObterRecebimentosDoMesUseCase recebimentos;

  setUp(() {
    final buscarServicos = MockBuscarServicos();
    final listarDespesas = MockListarDespesas();
    when(() => buscarServicos(usuarioId)).thenAnswer((_) async => plantoes);
    when(() => listarDespesas(usuarioId)).thenAnswer((_) async => despesas);
    obterPlantoes = ObterPlantoesMensaisUseCase(buscarServicos);
    obterDespesas = ObterDespesasMensaisUseCase(listarDespesas);
    recebimentos = obterRecebimentosDe(plantoes);

    repo = MockDashboardRepo();
    when(() => repo.buscarMetas(usuarioId, 11, 2026)).thenAnswer(
      (_) async => [
        const MetaEconomia(
          id: 'm1',
          usuarioId: usuarioId,
          mes: 11,
          ano: 2026,
          valorMeta: 3800,
          percentualAlerta: 80,
          nome: 'Reserva',
        ),
      ],
    );
  });

  test(
    'Home: saldo do mês = recebido (PAGO + PARCIAL, por competência) − despesas',
    () async {
      final resumo = await ObterResumoFinanceiroUseCase(
        obterDespesasMensaisUseCase: obterDespesas,
        obterPlantoesMensaisUseCase: obterPlantoes,
        obterRecebimentosDoMesUseCase: recebimentos,
      )(usuarioId, mesReferencia: novembro);

      expect(resumo.saldoMes, saldoEsperado);
      expect(resumo.totalDespesasMes, despesasEsperadas);
    },
  );

  test(
    'Financeiro: receitas e saldo usam a mesma regra (inclui PAGO_PARCIAL)',
    () async {
      final dashboard = await BuscarDashboardUseCase(
        repo,
        obterPlantoes,
        obterDespesas,
        recebimentos,
      )(usuarioId, 11, 2026);

      expect(dashboard.totalReceitas, recebidoEsperado);
      expect(dashboard.totalDespesas, despesasEsperadas);
      expect(dashboard.saldo, saldoEsperado);
      // Gráfico de receitas soma o mesmo total do card.
      expect(
        dashboard.receitasPorHospital.fold<double>(0, (s, c) => s + c.valor),
        recebidoEsperado,
      );
      expect(
        dashboard.despesasPorCategoria.fold<double>(0, (s, c) => s + c.valor),
        despesasEsperadas,
      );
    },
  );

  test(
    'Relatórios: saldo (recebido − despesas) é o mesmo da Home e do Financeiro',
    () async {
      final relatorioPlantoes = await GerarRelatorioPlantoesUseCase(
        obterPlantoes,
        recebimentos,
      )(usuarioId, mes: novembro);
      final relatorioDespesas = await GerarRelatorioDespesasUseCase(
        obterDespesas,
      )(usuarioId, mes: novembro);

      expect(relatorioPlantoes.totalRecebido, recebidoEsperado);
      expect(
        relatorioPlantoes.totalRecebido - relatorioDespesas.total,
        saldoEsperado,
      );
      // Cancelado não conta como plantão do mês: pago, parcial, competência-nov e
      // pendente = 4 (competência-dez e cancelado ficam de fora).
      expect(relatorioPlantoes.quantidade, 4);

      final mes = MesComparativo(
        mes: novembro,
        totalDespesas: relatorioDespesas.total,
        totalPlantoes: relatorioPlantoes.total,
        totalRecebido: relatorioPlantoes.totalRecebido,
        quantidadeDespesas: relatorioDespesas.quantidade,
        quantidadePlantoes: relatorioPlantoes.quantidade,
      );
      expect(mes.saldo, saldoEsperado);
    },
  );

  test(
    'Metas: a economia comparada à meta é o mesmo saldo das outras telas',
    () async {
      final dashboard = await BuscarDashboardUseCase(
        repo,
        obterPlantoes,
        obterDespesas,
        recebimentos,
      )(usuarioId, 11, 2026);
      final meta = dashboard.metas.single;

      // A página passa `data.saldo` como economiaAtual de cada meta.
      expect(meta.percentualAtingido(dashboard.saldo), 50.0); // 1900 / 3800
    },
  );

  test(
    'card "Plantões" da Home = card "Plantões" dos Relatórios (mês, sem cancelados)',
    () async {
      final home = await ObterResumoFinanceiroUseCase(
        obterDespesasMensaisUseCase: obterDespesas,
        obterPlantoesMensaisUseCase: obterPlantoes,
        obterRecebimentosDoMesUseCase: recebimentos,
      )(usuarioId, mesReferencia: novembro);
      final relatorio = await GerarRelatorioPlantoesUseCase(
        obterPlantoes,
        recebimentos,
      )(usuarioId, mes: novembro);

      // Previsto = esperado de pago, parcial, competência-nov e pendente (4 x 1.000).
      expect(home.totalPlantoesMes, 4000);
      expect(home.totalPlantoesMes, relatorio.total);
      expect(home.quantidadePlantoes, 4);
      expect(home.quantidadePlantoes, relatorio.quantidade);
    },
  );

  test(
    'card de pendentes conta só o que falta receber, de todos os meses',
    () async {
      final servicoRepo = MockServicoRepo();
      final pendenteDeAgosto = plantao(
        'pendente-agosto',
        data: DateTime(2026, 8, 10),
        status: StatusServico.pendente,
      );
      when(
        () => servicoRepo.buscarPorUsuario(usuarioId),
      ).thenAnswer((_) async => [...plantoes, pendenteDeAgosto]);

      final home = await ObterResumoFinanceiroUseCase(
        obterDespesasMensaisUseCase: obterDespesas,
        obterPlantoesMensaisUseCase: obterPlantoes,
        obterRecebimentosDoMesUseCase: recebimentos,
        servicoRepository: servicoRepo,
      )(usuarioId, mesReferencia: novembro);

      // A receber (RN-03), de todos os meses: o que falta dos três parciais
      // (400 + 500 + 600) e os dois pendentes, novembro e agosto (2 x 1.000).
      expect(home.quantidadePendentes, 5);
      expect(home.saldoPendente, 3500);
      // O card do mês não é afetado pelo plantão de agosto.
      expect(home.quantidadePlantoes, 4);
    },
  );

  test('as três telas concordam entre si', () async {
    final home = await ObterResumoFinanceiroUseCase(
      obterDespesasMensaisUseCase: obterDespesas,
      obterPlantoesMensaisUseCase: obterPlantoes,
      obterRecebimentosDoMesUseCase: recebimentos,
    )(usuarioId, mesReferencia: novembro);
    final financeiro = await BuscarDashboardUseCase(
      repo,
      obterPlantoes,
      obterDespesas,
      recebimentos,
    )(usuarioId, 11, 2026);
    final relPlantoes = await GerarRelatorioPlantoesUseCase(
      obterPlantoes,
      recebimentos,
    )(usuarioId, mes: novembro);
    final relDespesas = await GerarRelatorioDespesasUseCase(obterDespesas)(
      usuarioId,
      mes: novembro,
    );

    final saldoRelatorios = relPlantoes.totalRecebido - relDespesas.total;
    expect(home.saldoMes, financeiro.saldo);
    expect(financeiro.saldo, saldoRelatorios);
  });
}
