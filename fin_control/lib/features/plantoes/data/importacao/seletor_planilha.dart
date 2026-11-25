import 'package:file_picker/file_picker.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/services/leitor_planilha.dart';

/// Seletor nativo de arquivos, sem filtro de tipo: o Android filtra pelo MIME
/// que a origem informa (não pela extensão), e um .xlsx ou .csv marcado com
/// outro tipo ficaria bloqueado. Quem valida o formato é o `ILeitorPlanilha`.
class SeletorPlanilha implements ISeletorPlanilha {
  const SeletorPlanilha();

  @override
  Future<ArquivoPlanilha?> escolher() async {
    final arquivo = await FilePicker.pickFile(
      dialogTitle: 'Escolha a planilha de plantões',
    );
    if (arquivo == null) return null;
    return ArquivoPlanilha(
      nome: arquivo.name,
      bytes: await arquivo.readAsBytes(),
    );
  }
}
