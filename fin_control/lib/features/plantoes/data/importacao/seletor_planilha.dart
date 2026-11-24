import 'package:file_picker/file_picker.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/services/leitor_planilha.dart';

/// Seletor nativo de arquivos, filtrando planilhas.
class SeletorPlanilha implements ISeletorPlanilha {
  const SeletorPlanilha();

  @override
  Future<ArquivoPlanilha?> escolher() async {
    final arquivo = await FilePicker.pickFile(
      dialogTitle: 'Escolha a planilha de plantões',
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'csv'],
    );
    if (arquivo == null) return null;
    return ArquivoPlanilha(
      nome: arquivo.name,
      bytes: await arquivo.readAsBytes(),
    );
  }
}
