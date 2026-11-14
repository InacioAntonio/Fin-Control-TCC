import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';

/// Busca os dados do usuário e monta as tabelas do relatório escolhido.
/// Qualquer falha de busca derruba a exportação inteira (sem arquivo parcial).
class MontarExportacaoUseCase {
  final IServicoRepository _servicos;
  final DateTime Function() _agora;

  MontarExportacaoUseCase(this._servicos, {DateTime Function()? agora})
    : _agora = agora ?? DateTime.now;

  Future<PlanilhaExportacao> call({
    required String usuarioId,
    required FiltroExportacao filtro,
  }) async {
    final erro = filtro.validar();
    if (erro != null) throw Exception(erro);

    final tabelas = switch (filtro.relatorio) {
      TipoRelatorio.plantoes => [
        montarTabelaPlantoes(
          await _servicos.buscarPorUsuario(usuarioId),
          filtro,
        ),
      ],
      _ => throw Exception(
        'O relatório "${filtro.relatorio.label}" ainda não está disponível.',
      ),
    };

    return PlanilhaExportacao(
      nomeArquivo: nomeArquivo(filtro),
      tabelas: tabelas,
      rodape: rodapeExportacao(filtro, geradoEm: _agora()),
    );
  }
}
