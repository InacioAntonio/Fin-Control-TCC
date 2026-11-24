import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';

/// Converte a planilha montada nos bytes do arquivo (.xlsx ou .csv).
abstract interface class ICodificadorPlanilha {
  List<int> codificar(PlanilhaExportacao planilha);
}
