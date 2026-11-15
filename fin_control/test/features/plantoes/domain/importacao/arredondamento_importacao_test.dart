import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/services/interpretar_linhas_importacao.dart';
import 'package:flutter_test/flutter_test.dart';

/// O banco guarda o valor/hora com 2 casas: 800,00 em 12 h vira 66,67/h e o
/// plantão fica com 800,04. A prévia mostra o valor que será gravado.
void main() {
  PreviaImportacao ler(Object valor, Object horas) =>
      interpretarLinhasImportacao(
        nomeArquivo: 'p.csv',
        linhas: [
          ['Data', 'Local', 'Valor', 'Horas'],
          ['07/10/2026', 'Sobreaviso', valor, horas],
        ],
        servicos: const [],
        plantoes: const [],
      );

  test('divisão exata: sem aviso e soma igual à planilha', () {
    final previa = ler('1.500,00', '12');
    expect(previa.linhas.single.avisos, isEmpty);
    expect(previa.selecionar({}).somaPrevista, 1500);
  });

  test('divisão que não fecha: aviso e soma com o valor gravado', () {
    final previa = ler('800,00', '12');
    final linha = previa.linhas.single;
    expect(linha.situacao, SituacaoLinha.nova);
    expect(linha.valorHora, 66.67);
    expect(linha.valorGravado, 800.04);
    expect(linha.avisos.single, contains('R\$ 800,04'));
    expect(linha.avisos.single, contains('R\$ 66,67/h'));
    expect(previa.selecionar({}).somaPrevista, 800.04);
  });
}
