import 'package:fin_control/features/plantoes/domain/usecases/importacao_usecases.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:flutter/services.dart';

/// Planilha modelo empacotada em `assets/templates/` (RF-08). Gerada por
/// `tool/gerar_modelo_planilha.dart`.
class ModeloPlanilhaAsset implements IModeloPlanilha {
  const ModeloPlanilhaAsset();

  static const caminho = 'assets/templates/modelo_plantoes.xlsx';
  static const nomeArquivo = 'modelo_fincontrol_plantoes.xlsx';

  @override
  Future<ArquivoExportado> carregar() async {
    final dados = await rootBundle.load(caminho);
    return ArquivoExportado(
      nome: nomeArquivo,
      bytes: dados.buffer.asUint8List(dados.offsetInBytes, dados.lengthInBytes),
    );
  }
}
