import 'dart:io';

import 'package:fin_control/features/plantoes/data/importacao/leitor_planilha_impl.dart';
import 'package:fin_control/features/plantoes/data/importacao/modelo_planilha_asset.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/services/interpretar_linhas_importacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:flutter_test/flutter_test.dart';

/// O modelo em assets/templates é gerado por tool/gerar_modelo_planilha.dart.
/// Se este teste falhar depois de mudar `colunasPlantoes`, rode o script.
void main() {
  final bytes = File(ModeloPlanilhaAsset.caminho).readAsBytesSync();
  final linhas = const LeitorPlanilha().ler(
    ArquivoPlanilha(nome: 'modelo.xlsx', bytes: bytes),
  );

  test('cabeçalho do modelo = colunas do relatório Plantões', () {
    expect(linhas.first, colunasPlantoes);
  });

  test('a linha de exemplo importa sem erro e o rodapé é ignorado', () {
    final previa = interpretarLinhasImportacao(
      nomeArquivo: 'modelo.xlsx',
      linhas: linhas,
      servicos: const [],
      plantoes: const [],
    );
    final exemplo = previa.linhas.single;
    expect(exemplo.situacao, SituacaoLinha.nova);
    expect(exemplo.avisos, isEmpty);
    expect(exemplo.valorEsperado, 1500);
    expect(exemplo.recebido, 1000);
  });

  testWidgets('está empacotado no app (pubspec)', (tester) async {
    final arquivo = await const ModeloPlanilhaAsset().carregar();
    expect(arquivo.nome, endsWith('.xlsx'));
    expect(arquivo.bytes, bytes);
  });
}
