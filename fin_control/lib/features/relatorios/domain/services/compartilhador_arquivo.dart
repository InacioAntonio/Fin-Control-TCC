import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';

/// Entrega o arquivo exportado pelo "compartilhar" do celular.
abstract interface class ICompartilhadorArquivo {
  /// `true` se o médico escolheu para onde enviar; `false` se fechou o
  /// compartilhar sem escolher.
  Future<bool> compartilhar(ArquivoExportado arquivo);
}
