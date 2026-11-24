import 'dart:io';

import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/compartilhador_arquivo.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Grava o arquivo na pasta temporária do app e abre o compartilhar do
/// sistema (WhatsApp, Drive, e-mail, salvar em arquivos...).
class CompartilhadorArquivo implements ICompartilhadorArquivo {
  const CompartilhadorArquivo();

  static const _tiposMime = {
    'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'csv': 'text/csv',
  };

  @override
  Future<bool> compartilhar(ArquivoExportado arquivo) async {
    final pasta = await getTemporaryDirectory();
    final destino = File(
      '${pasta.path}${Platform.pathSeparator}${arquivo.nome}',
    );
    await destino.writeAsBytes(arquivo.bytes, flush: true);

    final extensao = arquivo.nome.split('.').last;
    final resultado = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(destino.path, mimeType: _tiposMime[extensao])],
        subject: arquivo.nome,
      ),
    );
    return resultado.status != ShareResultStatus.dismissed;
  }
}
