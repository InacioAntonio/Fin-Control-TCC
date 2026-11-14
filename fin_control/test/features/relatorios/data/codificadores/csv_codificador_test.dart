import 'dart:convert';

import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/relatorios/data/codificadores/csv_codificador.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:flutter_test/flutter_test.dart';

const _codificador = CsvCodificador();

PlanilhaExportacao _planilha(
  List<List<CelulaExportacao>> linhas, {
  List<String> colunas = const ['A'],
  List<CelulaExportacao>? total,
}) => PlanilhaExportacao(
  nomeArquivo: 'x.csv',
  tabelas: [
    TabelaExportacao(nome: 'T', colunas: colunas, linhas: linhas, total: total),
  ],
  rodape: const ['Fin-Control · teste', 'Gerado em 14/11/2026 09:05'],
);

/// Texto do arquivo sem o BOM, dividido em linhas (CRLF).
/// O BOM é conferido nos bytes: `utf8.decode` o descarta ao decodificar.
List<String> _linhas(List<int> bytes) {
  expect(bytes.take(3), [0xEF, 0xBB, 0xBF], reason: 'BOM ausente');
  final semBom = utf8.decode(bytes.sublist(3));
  expect(semBom.endsWith('\r\n'), isTrue);
  return semBom.substring(0, semBom.length - 2).split('\r\n');
}

/// Célula única de uma linha só de dados.
String _uma(CelulaExportacao c) => _linhas(
  _codificador.codificar(
    _planilha([
      [c],
    ]),
  ),
)[1];

void main() {
  group('Estrutura', () {
    test('BOM UTF-8 nos 3 primeiros bytes', () {
      final bytes = _codificador.codificar(_planilha(const []));
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
    });

    test('cabeçalho na linha 1, dados, Total; sem rodapé', () {
      final linhas = _linhas(
        _codificador.codificar(
          _planilha(
            [
              [const CelulaTexto('x'), CelulaMoeda(1)],
              [const CelulaTexto('y'), CelulaMoeda(2)],
            ],
            colunas: const ['Nome', 'Valor'],
            total: [const CelulaTexto('Total'), CelulaMoeda(3)],
          ),
        ),
      );
      expect(linhas, ['Nome;Valor', 'x;1,00', 'y;2,00', 'Total;3,00']);
    });

    test('tabela vazia: só cabeçalho', () {
      expect(
        _linhas(
          _codificador.codificar(
            _planilha(const [], colunas: const ['A', 'B']),
          ),
        ),
        ['A;B'],
      );
    });

    test('célula vazia mantém a coluna (mesmo nº de separadores)', () {
      final linhas = _linhas(
        _codificador.codificar(
          _planilha(
            [
              [
                const CelulaVazia(),
                const CelulaTexto('b'),
                const CelulaVazia(),
              ],
            ],
            colunas: const ['A', 'B', 'C'],
          ),
        ),
      );
      expect(linhas[1], ';b;');
    });
  });

  group('Números (Excel BR reconhece como número)', () {
    test('moeda com vírgula, 2 casas, sem milhar e sem R\$', () {
      expect(_uma(CelulaMoeda(1450)), '1450,00');
      expect(_uma(CelulaMoeda(1234567.8)), '1234567,80');
      expect(_uma(CelulaMoeda(0.3)), '0,30');
      expect(_uma(CelulaMoeda(0)), '0,00');
    });

    test('negativo continua número (sem apóstrofo)', () {
      expect(_uma(CelulaMoeda(-180)), '-180,00');
      expect(_uma(CelulaNumero(-2)), '-2');
    });

    test('-0,001 não vira "-0,00"', () {
      expect(_uma(CelulaMoeda(-0.001)), '0,00');
    });

    test('horas: inteiro sem casas, fração com vírgula', () {
      expect(_uma(CelulaNumero(12)), '12');
      expect(_uma(CelulaNumero(12.0)), '12');
      expect(_uma(CelulaNumero(12.5)), '12,5');
      expect(_uma(CelulaNumero(0.25)), '0,25');
    });
  });

  group('Datas', () {
    test('data DD/MM/AAAA com zero à esquerda', () {
      expect(_uma(CelulaData(DateTime(2026, 3, 5))), '05/03/2026');
    });

    test('competência MM/AAAA', () {
      expect(_uma(CelulaCompetencia(DateTime(2026, 3, 19))), '03/2026');
    });
  });

  group('Texto sujo', () {
    test('com ; vai entre aspas', () {
      expect(_uma(const CelulaTexto('ala B; leito 3')), '"ala B; leito 3"');
    });

    test('aspas são duplicadas', () {
      expect(
        _uma(const CelulaTexto('Clínica "São Lucas"')),
        '"Clínica ""São Lucas"""',
      );
    });

    test('quebra de linha fica dentro das aspas', () {
      final bytes = _codificador.codificar(
        _planilha([
          [const CelulaTexto('linha 1\nlinha 2')],
        ]),
      );
      expect(utf8.decode(bytes), contains('"linha 1\nlinha 2"'));
    });

    test('acento e emoji preservados', () {
      expect(
        _uma(const CelulaTexto('Plantão 🩺 São José')),
        'Plantão 🩺 São José',
      );
    });
  });

  group('Escape contra fórmula (RN-08)', () {
    test('= + - @ no início recebem apóstrofo', () {
      expect(_uma(const CelulaTexto('=SOMA(A1:A9)')), "'=SOMA(A1:A9)");
      expect(_uma(const CelulaTexto('+55 84 99999')), "'+55 84 99999");
      expect(_uma(const CelulaTexto('-remédio')), "'-remédio");
      expect(_uma(const CelulaTexto('@contato')), "'@contato");
    });

    test('= no meio do texto não é escapado', () {
      expect(_uma(const CelulaTexto('a=b')), 'a=b');
    });

    test('fórmula com ; recebe apóstrofo e aspas', () {
      expect(_uma(const CelulaTexto('=A1;B1')), "\"'=A1;B1\"");
    });
  });

  group('Pior caso', () {
    test('mais de uma tabela → ArgumentError', () {
      final t = TabelaExportacao(
        nome: 'T',
        colunas: const ['A'],
        linhas: const [],
      );
      expect(
        () => _codificador.codificar(
          PlanilhaExportacao(
            nomeArquivo: 'x',
            tabelas: [t, t],
            rodape: const [],
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  test('cenário da spec: linha do plantão A no relatório Plantões', () {
    final a = Servico(
      id: 'A',
      usuarioId: 'u1',
      tipo: const TipoServico(
        id: 'uti',
        usuarioId: 'u1',
        nome: 'UTI Walfredo 12h',
        valorServico: 1450,
      ),
      data: DateTime(2026, 10, 5),
      valorHora: 1450 / 12,
      quantidade: 12,
      valorRecebidoReal: 1450,
      status: StatusServico.pago,
      tipoPlantao: TipoPlantao.diurno,
      origemPlantao: OrigemPlantao.fixo,
    );
    final tabela = montarTabelaPlantoes(
      [a],
      FiltroExportacao(
        relatorio: TipoRelatorio.plantoes,
        mesInicial: DateTime(2026, 10),
        mesFinal: DateTime(2026, 10),
        formato: FormatoArquivo.csv,
      ),
    );
    final linhas = _linhas(
      _codificador.codificar(
        PlanilhaExportacao(
          nomeArquivo: 'x',
          tabelas: [tabela],
          rodape: const [],
        ),
      ),
    );

    expect(linhas[0], colunasPlantoes.join(';'));
    expect(
      linhas[1],
      '05/10/2026;10/2026;UTI Walfredo 12h;Diurno;Fixo;12;1450,00;1450,00;0,00;0,00;0,00;PAGO;;',
    );
    expect(linhas[2], startsWith('Total;;;;;12;1450,00;'));
  });
}
