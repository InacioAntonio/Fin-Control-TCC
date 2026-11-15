// Gera assets/templates/modelo_plantoes.xlsx (spec da importação, RF-08).
// Rodar de novo sempre que `colunasPlantoes` mudar:
//   dart run tool/gerar_modelo_planilha.dart
import 'dart:io';

import 'package:fin_control/features/relatorios/data/codificadores/xlsx_codificador.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';

void main() {
  final planilha = PlanilhaExportacao(
    nomeArquivo: 'modelo_fincontrol_plantoes.xlsx',
    tabelas: [
      TabelaExportacao(
        nome: 'Plantões',
        colunas: colunasPlantoes,
        linhas: [
          [
            CelulaData(DateTime(2026, 10, 5)),
            CelulaCompetencia(DateTime(2026, 10)),
            const CelulaTexto('UTI Hospital Exemplo'),
            const CelulaTexto('Noturno'),
            const CelulaTexto('Fixo'),
            CelulaNumero(12),
            CelulaMoeda(1500),
            CelulaMoeda(1000),
            CelulaMoeda(0),
            CelulaMoeda(0),
            CelulaMoeda(500),
            const CelulaTexto('PARCIAL'),
            const CelulaVazia(),
            const CelulaTexto('Linha de exemplo: substitua pelos seus plantões'),
          ],
        ],
      ),
    ],
    rodape: const [
      'Fin-Control · Planilha modelo: uma linha por plantão. Obrigatórias: '
          'Data, Serviço (local) e Valor esperado.',
      'Fin-Control · Em aberto e Status são calculados pelo app; em Status, '
          'só CANCELADO é lido.',
    ],
  );
  File('assets/templates/modelo_plantoes.xlsx')
    ..createSync(recursive: true)
    ..writeAsBytesSync(const XlsxCodificador().codificar(planilha));
  stdout.writeln('assets/templates/modelo_plantoes.xlsx gerado.');
}
