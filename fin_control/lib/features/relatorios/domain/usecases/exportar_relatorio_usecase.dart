import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/codificador_planilha.dart';
import 'package:fin_control/features/relatorios/domain/services/compartilhador_arquivo.dart';
import 'package:fin_control/features/relatorios/domain/usecases/montar_exportacao_usecase.dart';

/// Monta o relatório, gera o arquivo no formato escolhido e abre o
/// compartilhar. Se a montagem falhar, nada é compartilhado.
class ExportarRelatorioUseCase {
  final MontarExportacaoUseCase _montar;
  final Map<FormatoArquivo, ICodificadorPlanilha> _codificadores;
  final ICompartilhadorArquivo _compartilhador;

  ExportarRelatorioUseCase(
    this._montar,
    this._codificadores,
    this._compartilhador,
  );

  /// O arquivo enviado, ou `null` se o médico fechou o compartilhar sem
  /// escolher para onde enviar.
  Future<ArquivoExportado?> call({
    required String usuarioId,
    required FiltroExportacao filtro,
  }) async {
    final codificador = _codificadores[filtro.formato];
    if (codificador == null) {
      throw StateError('Formato ${filtro.formato.extensao} sem codificador.');
    }
    final planilha = await _montar(usuarioId: usuarioId, filtro: filtro);
    final arquivo = ArquivoExportado(
      nome: planilha.nomeArquivo,
      bytes: codificador.codificar(planilha),
    );
    final enviado = await _compartilhador.compartilhar(arquivo);
    return enviado ? arquivo : null;
  }
}
