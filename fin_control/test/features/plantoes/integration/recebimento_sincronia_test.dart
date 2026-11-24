import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart';
import 'package:fin_control/features/dashboard/presentation/providers/dashboard_providers.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/resumo_recebimentos.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:fin_control/features/plantoes/presentation/providers/plantoes_providers.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}

class MockDespesas extends Mock implements ObterDespesasMensaisUseCase {}

class MockGetUsuarioAtual extends Mock implements GetUsuarioAtualUseCase {}

/// Banco em memória que imita o gatilho: a cada mudança nos lançamentos, o
/// agregado do plantão (recebido, glosas e status) é recalculado pela mesma
/// regra do domínio (`ResumoRecebimentos`), que a migration reproduz em SQL.
class BancoEmMemoria implements IRecebimentoRepository {
  final Servico base;
  final List<Recebimento> lancamentos = [];
  var _seq = 0;

  BancoEmMemoria(this.base);

  Servico get plantao {
    final r = ResumoRecebimentos.calcular(
      esperado: base.valorEsperado,
      cancelado: base.status == StatusServico.cancelado,
      lancamentos: lancamentos,
    );
    return base.copyWith(
      valorRecebidoReal: r.recebido,
      glosa: r.glosaReconhecida,
      glosaContestada: r.glosaContestada,
      status: r.status,
    );
  }

  @override
  Future<List<Recebimento>> listarPorServico(String servicoId) async =>
      lancamentos.where((l) => l.servicoId == servicoId).toList();

  @override
  Future<List<Recebimento>> listarPorCompetencia(
    String usuarioId,
    DateTime mes,
  ) async => lancamentos
      .where(
        (l) =>
            l.competencia.year == mes.year && l.competencia.month == mes.month,
      )
      .map(
        (l) => Recebimento(
          id: l.id,
          servicoId: l.servicoId,
          valorRecebido: l.valorRecebido,
          competencia: l.competencia,
          tipoServicoNome: base.tipo.nome,
        ),
      )
      .toList();

  @override
  Future<void> criarEmLote(List<Recebimento> rs) async {
    for (final r in rs) {
      await criar(r);
    }
  }

  @override
  Future<void> criar(Recebimento r) async {
    lancamentos.add(
      Recebimento(
        id: 'r${++_seq}',
        servicoId: r.servicoId,
        valorRecebido: r.valorRecebido,
        valorGlosa: r.valorGlosa,
        situacaoGlosa: r.situacaoGlosa,
        motivoGlosa: r.motivoGlosa,
        dataPagamento: r.dataPagamento,
        competencia: r.competencia,
      ),
    );
  }

  @override
  Future<void> atualizar(Recebimento r) async {
    final i = lancamentos.indexWhere((l) => l.id == r.id);
    lancamentos[i] = r;
  }

  @override
  Future<void> excluir(String id) async =>
      lancamentos.removeWhere((l) => l.id == id);
}

void main() {
  const usuarioId = 'u1';
  late BancoEmMemoria banco;
  late ProviderContainer container;

  setUp(() async {
    final hoje = DateTime.now();
    banco = BancoEmMemoria(
      Servico(
        id: 's1',
        usuarioId: usuarioId,
        tipo: const TipoServico(
          id: 't1',
          usuarioId: usuarioId,
          nome: 'UTI',
          valorServico: 0,
        ),
        data: DateTime(hoje.year, hoje.month, 1),
        valorHora: 900,
        quantidade: 1,
        valorRecebidoReal: 0,
        status: StatusServico.pendente,
      ),
    );

    final servicoRepo = MockServicoRepository();
    when(
      () => servicoRepo.buscarPorUsuario(usuarioId),
    ).thenAnswer((_) async => [banco.plantao]);

    final despesas = MockDespesas();
    when(
      () => despesas(usuarioId, mesReferencia: any(named: 'mesReferencia')),
    ).thenAnswer((_) async => []);

    final usuario = MockGetUsuarioAtual();
    when(() => usuario()).thenAnswer(
      (_) async => const Usuario(id: usuarioId, email: 'a@b.c', nome: 'Dr.'),
    );

    final buscarServicos = BuscarServicosUseCase(servicoRepo);
    final obterRecebimentos = ObterRecebimentosDoMesUseCase(banco);

    await getIt.reset();
    getIt
      ..registerSingleton<GetUsuarioAtualUseCase>(usuario)
      ..registerSingleton<BuscarServicosUseCase>(buscarServicos)
      ..registerSingleton<ObterRecebimentosDoMesUseCase>(obterRecebimentos)
      ..registerSingleton<RegistrarRecebimentoUseCase>(
        RegistrarRecebimentoUseCase(banco),
      )
      ..registerSingleton<EditarRecebimentoUseCase>(
        EditarRecebimentoUseCase(banco),
      )
      ..registerSingleton<ExcluirRecebimentoUseCase>(
        ExcluirRecebimentoUseCase(banco),
      )
      ..registerSingleton<ListarRecebimentosDoPlantaoUseCase>(
        ListarRecebimentosDoPlantaoUseCase(banco),
      )
      ..registerSingleton<ObterResumoFinanceiroUseCase>(
        ObterResumoFinanceiroUseCase(
          obterDespesasMensaisUseCase: despesas,
          obterPlantoesMensaisUseCase: ObterPlantoesMensaisUseCase(
            buscarServicos,
          ),
          obterRecebimentosDoMesUseCase: obterRecebimentos,
          servicoRepository: servicoRepo,
        ),
      );

    container = ProviderContainer(retry: semRetryAutomatico);
    addTearDown(container.dispose);
    // Mantém Home e Histórico vivos, como numa sessão real.
    container.listen(resumoHomeProvider, (_, _) {});
    container.listen(plantoesPendentesProvider(null), (_, _) {});
  });

  tearDown(() async => getIt.reset());

  Future<({double pendenteHome, double aReceberHistorico, double saldoMes})>
  leitura() async {
    final home = await container.read(resumoHomeProvider.future);
    final historico = await container.read(
      plantoesPendentesProvider(null).future,
    );
    return (
      pendenteHome: home.saldoPendente,
      aReceberHistorico: historico.totais.aReceber,
      saldoMes: home.saldoMes,
    );
  }

  Future<void> registrar(
    double valor, {
    double glosa = 0,
    bool contestada = false,
  }) => container
      .read(recebimentoAcoesProvider.notifier)
      .registrar(
        servico: banco.plantao,
        valorRecebido: valor,
        valorGlosa: glosa,
        situacaoGlosa: glosa > 0
            ? (contestada
                  ? SituacaoGlosa.contestada
                  : SituacaoGlosa.reconhecida)
            : null,
        motivoGlosa: contestada ? 'hora extra' : null,
      );

  test(
    'pagamento em partes: Home e Histórico concordam em cada etapa',
    () async {
      var l = await leitura();
      expect(l.pendenteHome, 900);
      expect(l.aReceberHistorico, 900);

      await registrar(500);
      l = await leitura();
      expect(
        l.pendenteHome,
        400,
        reason: 'o que falta do parcial entra em a receber',
      );
      expect(l.aReceberHistorico, l.pendenteHome);
      expect(l.saldoMes, 500);

      await registrar(400);
      l = await leitura();
      expect(l.pendenteHome, 0);
      expect(l.aReceberHistorico, 0);
      expect(l.saldoMes, 900);
    },
  );

  test(
    'glosa contestada continua a receber; reconhecida fecha a conta',
    () async {
      await registrar(800, glosa: 100, contestada: true);
      var l = await leitura();
      expect(l.pendenteHome, 100);
      expect(l.aReceberHistorico, 100);
      expect(banco.plantao.status, StatusServico.divergente);

      // Resolver = editar o lançamento: o médico desiste e passa a reconhecer.
      final lancamento = banco.lancamentos.single;
      await container
          .read(recebimentoAcoesProvider.notifier)
          .editar(
            Recebimento(
              id: lancamento.id,
              servicoId: lancamento.servicoId,
              valorRecebido: 800,
              valorGlosa: 100,
              situacaoGlosa: SituacaoGlosa.reconhecida,
              dataPagamento: lancamento.dataPagamento,
              competencia: lancamento.competencia,
            ),
          );
      l = await leitura();
      expect(l.pendenteHome, 0);
      expect(banco.plantao.status, StatusServico.pago);
    },
  );

  test('excluir um pagamento devolve o saldo para "a receber"', () async {
    await registrar(900);
    var l = await leitura();
    expect(l.pendenteHome, 0);

    await container
        .read(recebimentoAcoesProvider.notifier)
        .excluir(banco.lancamentos.single);
    l = await leitura();
    expect(l.pendenteHome, 900);
    expect(l.aReceberHistorico, 900);
    expect(l.saldoMes, 0);
  });
}
