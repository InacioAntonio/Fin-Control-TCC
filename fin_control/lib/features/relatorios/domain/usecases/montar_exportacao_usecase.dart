import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_balanco.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_despesas.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_pagamentos.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_por_servico.dart';

/// Busca só os dados que o relatório escolhido usa, em paralelo, e monta as
/// tabelas. Qualquer falha de busca derruba a exportação inteira (sem arquivo
/// parcial).
class MontarExportacaoUseCase {
  final IServicoRepository _servicos;
  final IRecebimentoRepository _recebimentos;
  final IDespesaRepository _despesas;
  final DateTime Function() _agora;

  MontarExportacaoUseCase(
    this._servicos,
    this._recebimentos,
    this._despesas, {
    DateTime Function()? agora,
  }) : _agora = agora ?? DateTime.now;

  Future<PlanilhaExportacao> call({
    required String usuarioId,
    required FiltroExportacao filtro,
  }) async {
    final erro = filtro.validar();
    if (erro != null) throw Exception(erro);

    final relatorio = filtro.relatorio;
    final completo = relatorio == TipoRelatorio.completo;
    final usaPlantoes = relatorio != TipoRelatorio.despesas;
    final usaRecebimentos =
        completo ||
        relatorio == TipoRelatorio.pagamentos ||
        relatorio == TipoRelatorio.balanco;
    final usaDespesas =
        completo ||
        relatorio == TipoRelatorio.despesas ||
        relatorio == TipoRelatorio.balanco;

    // eagerError: o primeiro erro sobe como veio, sem esperar as outras buscas.
    final buscas = await Future.wait<Object>([
      usaPlantoes
          ? _servicos.buscarPorUsuario(usuarioId)
          : Future.value(<Servico>[]),
      usaRecebimentos
          ? Future.wait(
              filtro.meses.map(
                (mes) => _recebimentos.listarPorCompetencia(usuarioId, mes),
              ),
              eagerError: true,
            ).then((porMes) => porMes.expand((r) => r).toList())
          : Future.value(<Recebimento>[]),
      usaDespesas
          ? _despesas.buscarPorUsuario(usuarioId)
          : Future.value(<Despesa>[]),
    ], eagerError: true);
    final plantoes = buscas[0] as List<Servico>;
    final recebimentos = buscas[1] as List<Recebimento>;
    final despesas = buscas[2] as List<Despesa>;

    TabelaExportacao montar(TipoRelatorio tipo) => switch (tipo) {
      TipoRelatorio.plantoes => montarTabelaPlantoes(plantoes, filtro),
      TipoRelatorio.pagamentos => montarTabelaPagamentos(
        recebimentos,
        plantoes,
        filtro,
      ),
      TipoRelatorio.porServico => montarTabelaPorServico(plantoes, filtro),
      TipoRelatorio.despesas => montarTabelaDespesas(despesas, filtro),
      TipoRelatorio.balanco => montarTabelaBalanco(
        plantoes: plantoes,
        despesas: despesas,
        recebimentos: recebimentos,
        filtro: filtro,
      ),
      TipoRelatorio.completo => throw StateError('Completo não é uma aba.'),
    };

    return PlanilhaExportacao(
      nomeArquivo: nomeArquivo(filtro),
      // Completo: uma aba por relatório, na ordem da spec (seção 8).
      tabelas: completo
          ? [
              for (final tipo in const [
                TipoRelatorio.balanco,
                TipoRelatorio.plantoes,
                TipoRelatorio.pagamentos,
                TipoRelatorio.porServico,
                TipoRelatorio.despesas,
              ])
                montar(tipo),
            ]
          : [montar(relatorio)],
      rodape: rodapeExportacao(filtro, geradoEm: _agora()),
    );
  }
}
