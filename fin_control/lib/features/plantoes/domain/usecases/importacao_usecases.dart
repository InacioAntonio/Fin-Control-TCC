import 'package:fin_control/core/helpers/uuid.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/services/interpretar_linhas_importacao.dart';
import 'package:fin_control/features/plantoes/domain/services/leitor_planilha.dart';
import 'package:fin_control/features/plantoes/domain/usecases/validar_observacao_lgpd_usecase.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/compartilhador_arquivo.dart';

/// Etapas 1 e 2: lê o arquivo, busca serviços e plantões do usuário e monta a
/// prévia. Não grava nada (dry-run).
class PrepararImportacaoUseCase {
  final ILeitorPlanilha _leitor;
  final TipoServicoRepository _tipos;
  final IServicoRepository _plantoes;
  final ValidarObservacaoLgpdUseCase _lgpd;

  const PrepararImportacaoUseCase(
    this._leitor,
    this._tipos,
    this._plantoes,
    this._lgpd,
  );

  Future<PreviaImportacao> call({
    required String usuarioId,
    required ArquivoPlanilha arquivo,
  }) async {
    // Lê antes de ir à rede: arquivo inválido não gasta requisição.
    final linhas = _leitor.ler(arquivo);
    final (servicos, plantoes) = await (
      _tipos.getTiposServico(usuarioId),
      _plantoes.buscarPorUsuario(usuarioId),
    ).wait;
    return interpretarLinhasImportacao(
      nomeArquivo: arquivo.nome,
      linhas: linhas,
      servicos: servicos,
      plantoes: plantoes,
      validarLgpd: _lgpd,
    );
  }
}

/// A gravação falhou e a compensação também: parte ficou gravada (Risco 2).
class ImportacaoIncompleta implements Exception {
  final int plantoesGravados;
  const ImportacaoIncompleta(this.plantoesGravados);

  @override
  String toString() => plantoesGravados == 0
      ? 'Exception: A importação falhou e os serviços novos ficaram '
            'cadastrados. Confira em Serviços e exclua os que não quiser.'
      : 'Exception: A importação falhou no meio e $plantoesGravados plantões '
            'ficaram gravados. Confira o Histórico e exclua os que não quiser.';
}

/// Etapa 3: grava em lote, no máximo 3 requisições (RF-06): serviços novos →
/// plantões → lançamentos. Se plantões ou lançamentos falharem, exclui o que
/// esta importação criou (RN-08) e relança o erro original.
class ConfirmarImportacaoUseCase {
  final TipoServicoRepository _tipos;
  final IServicoRepository _plantoes;
  final IRecebimentoRepository _recebimentos;
  final String Function() _gerarId;

  static const motivoContestada = 'Contestada na planilha importada';

  const ConfirmarImportacaoUseCase(
    this._tipos,
    this._plantoes,
    this._recebimentos, {
    String Function() gerarId = gerarUuid,
  }) : _gerarId = gerarId;

  Future<ResultadoImportacao> call({
    required String usuarioId,
    required PreviaImportacao previa,
    required Set<int> duplicadasIncluidas,
  }) async {
    final linhas = previa.selecionar(duplicadasIncluidas).linhas;
    if (linhas.isEmpty) {
      return const ResultadoImportacao(plantoes: 0, servicosCriados: 0);
    }

    final novos = _servicosNovos(linhas, usuarioId);
    final plantoes = [
      for (final l in linhas) _plantao(l, usuarioId, _servicoDa(l, novos)),
    ];
    final lancamentos = [
      for (final (i, l) in linhas.indexed) ..._lancamentos(l, plantoes[i].id),
    ];

    await _tipos.criarEmLote(novos.values.toList());
    try {
      await _plantoes.registrarEmLote(plantoes);
    } catch (_) {
      await _desfazer(servicos: novos.values, plantoes: const []);
      rethrow;
    }
    try {
      await _recebimentos.criarEmLote(lancamentos);
    } catch (_) {
      await _desfazer(servicos: novos.values, plantoes: plantoes);
      rethrow;
    }

    return ResultadoImportacao(
      plantoes: plantoes.length,
      servicosCriados: novos.length,
    );
  }

  /// Um serviço por nome normalizado, com valor-base = valor/hora da
  /// primeira linha dele (RN-04).
  Map<String, TipoServico> _servicosNovos(
    List<LinhaImportacao> linhas,
    String usuarioId,
  ) {
    final novos = <String, TipoServico>{};
    for (final l in linhas.where((l) => l.servicoExistente == null)) {
      novos.putIfAbsent(
        normalizarNomeServico(l.servico),
        () => TipoServico(
          id: _gerarId(),
          usuarioId: usuarioId,
          nome: l.servico.trim(),
          valorServico: _centavos(l.valorHora),
        ),
      );
    }
    return novos;
  }

  TipoServico _servicoDa(LinhaImportacao l, Map<String, TipoServico> novos) =>
      l.servicoExistente ?? novos[normalizarNomeServico(l.servico)]!;

  Servico _plantao(LinhaImportacao l, String usuarioId, TipoServico tipo) =>
      Servico(
        id: _gerarId(),
        usuarioId: usuarioId,
        tipo: tipo,
        data: l.data!,
        valorHora: l.valorHora,
        quantidade: l.horas,
        valorRecebidoReal: 0,
        status: l.cancelado ? StatusServico.cancelado : StatusServico.pendente,
        tipoPlantao: l.tipoPlantao,
        origemPlantao: l.origem,
        observacoes: l.observacoes,
        notaFiscal: l.notaFiscal,
        mesCompetencia: l.competencia,
      );

  /// RN-06: recebido + glosa reconhecida num lançamento; glosa contestada em
  /// outro. Cancelado não tem lançamento (RN-07).
  List<Recebimento> _lancamentos(LinhaImportacao l, String plantaoId) {
    if (l.cancelado) return const [];
    return [
      if (l.recebido > 0 || l.glosaReconhecida > 0)
        Recebimento(
          id: '',
          servicoId: plantaoId,
          valorRecebido: l.recebido,
          valorGlosa: l.glosaReconhecida,
          situacaoGlosa: l.glosaReconhecida > 0
              ? SituacaoGlosa.reconhecida
              : null,
          competencia: l.mesReferencia,
          notaFiscal: l.notaFiscal,
        ),
      if (l.glosaContestada > 0)
        Recebimento(
          id: '',
          servicoId: plantaoId,
          valorRecebido: 0,
          valorGlosa: l.glosaContestada,
          situacaoGlosa: SituacaoGlosa.contestada,
          motivoGlosa: motivoContestada,
          competencia: l.mesReferencia,
        ),
    ];
  }

  Future<void> _desfazer({
    required Iterable<TipoServico> servicos,
    required List<Servico> plantoes,
  }) async {
    try {
      // Lançamentos saem junto com o plantão (ON DELETE CASCADE).
      await _plantoes.excluirVarios([for (final p in plantoes) p.id]);
      await _tipos.excluirVarios([for (final s in servicos) s.id]);
    } catch (_) {
      throw ImportacaoIncompleta(plantoes.length);
    }
  }

  static double _centavos(double v) => (v * 100).round() / 100;
}

/// Arquivo da planilha modelo empacotado no app (RF-08).
abstract interface class IModeloPlanilha {
  Future<ArquivoExportado> carregar();
}

/// "Baixar planilha modelo": abre o compartilhar com o modelo. `false` se o
/// médico fechou sem escolher.
class CompartilharModeloUseCase {
  final IModeloPlanilha _modelo;
  final ICompartilhadorArquivo _compartilhador;

  const CompartilharModeloUseCase(this._modelo, this._compartilhador);

  Future<bool> call() async =>
      _compartilhador.compartilhar(await _modelo.carregar());
}
