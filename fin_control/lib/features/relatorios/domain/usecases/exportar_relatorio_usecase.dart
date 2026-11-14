import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/codificador_planilha.dart';
import 'package:fin_control/features/relatorios/domain/usecases/montar_exportacao_usecase.dart';

/// Monta o relatório e gera o arquivo no formato escolhido.
class ExportarRelatorioUseCase {
  final MontarExportacaoUseCase _montar;
  final Map<FormatoArquivo, ICodificadorPlanilha> _codificadores;

  ExportarRelatorioUseCase(this._montar, this._codificadores);

  Future<ArquivoExportado> call({
    required String usuarioId,
    required FiltroExportacao filtro,
  }) async {
    final codificador = _codificadores[filtro.formato];
    if (codificador == null) {
      throw StateError('Formato ${filtro.formato.extensao} sem codificador.');
    }
    final planilha = await _montar(usuarioId: usuarioId, filtro: filtro);
    return ArquivoExportado(
      nome: planilha.nomeArquivo,
      bytes: codificador.codificar(planilha),
    );
  }
}
