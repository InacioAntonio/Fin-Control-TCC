import 'package:fin_control/features/dashboard/domain/entities/resumo_financeiro_entity.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';

class ObterResumoFinanceiroUseCase {
  final ObterDespesasMensaisUseCase _obterDespesasMensais;
  final ObterPlantoesMensaisUseCase _obterPlantoesMensais;
  final IServicoRepository? _servicoRepository;

  const ObterResumoFinanceiroUseCase({
    required ObterDespesasMensaisUseCase obterDespesasMensaisUseCase,
    required ObterPlantoesMensaisUseCase obterPlantoesMensaisUseCase,
    IServicoRepository? servicoRepository,
  }) : _obterDespesasMensais = obterDespesasMensaisUseCase,
       _obterPlantoesMensais = obterPlantoesMensaisUseCase,
       _servicoRepository = servicoRepository;

  Future<ResumoFinanceiroEntity> call(
    String usuarioId, {
    DateTime? mesReferencia,
  }) async {
    final despesas = await _obterDespesasMensais(
      usuarioId,
      mesReferencia: mesReferencia,
    );
    final plantoesMes = await _obterPlantoesMensais(
      usuarioId,
      mesReferencia: mesReferencia,
    );

    // Consome o mesmo IServicoRepository que a aba Plantões usa.
    // Isso garante que plantões pendentes de qualquer mês sejam contabilizados.
    final repo = _servicoRepository;
    final todosPlantoes = repo != null
        ? await repo.buscarPorUsuario(usuarioId)
        : plantoesMes;

    final totalDespesas = despesas.fold<double>(0, (sum, d) => sum + d.valor);

    double totalPlantoesRecebido = 0;
    for (final p in plantoesMes) {
      if (p.status == StatusServico.pago || p.status == StatusServico.pagoParcial) {
        totalPlantoesRecebido += p.valorRecebidoReal;
      }
    }

    // Saldo pendente: acumula todos os plantões pendentes (mesmo de meses anteriores)
    double totalPlantoesPendente = 0;
    for (final p in todosPlantoes) {
      if (p.status == StatusServico.pendente ||
          p.status == StatusServico.atrasado ||
          p.status == StatusServico.divergente) {
        totalPlantoesPendente += p.valorEsperado;
      }
    }

    // Total de plantões previstos/realizados no mês de referência
    double totalPlantoesMes = 0;
    for (final p in plantoesMes) {
      if (p.status == StatusServico.pago || p.status == StatusServico.pagoParcial) {
        totalPlantoesMes += p.valorRecebidoReal;
      } else if (p.status == StatusServico.pendente || p.status == StatusServico.atrasado) {
        totalPlantoesMes += p.valorEsperado;
      }
    }

    String? categoriaMaior;
    double? valorMaior;

    if (despesas.isNotEmpty) {
      final mapaCategorias = <String, double>{};
      for (final despesa in despesas) {
        final nome = despesa.categoria.nome;
        mapaCategorias[nome] = (mapaCategorias[nome] ?? 0) + despesa.valor;
      }

      var maxValor = 0.0;
      for (final entry in mapaCategorias.entries) {
        if (entry.value > maxValor) {
          maxValor = entry.value;
          categoriaMaior = entry.key;
          valorMaior = entry.value;
        }
      }
    }

    // Se temos plantões no repositório, refletimos o total de plantões
    final qtdPlantoes = todosPlantoes.isNotEmpty ? todosPlantoes.length : plantoesMes.length;

    return ResumoFinanceiroEntity(
      saldoMes: totalPlantoesRecebido - totalDespesas,
      saldoPendente: totalPlantoesPendente,
      totalDespesasMes: totalDespesas,
      totalPlantoesMes: totalPlantoesMes,
      quantidadeDespesas: despesas.length,
      quantidadePlantoes: qtdPlantoes,
      categoriaMaiorDespesa: categoriaMaior,
      valorMaiorDespesa: valorMaior,
    );
  }
}
