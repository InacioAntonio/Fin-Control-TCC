import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/services/mapear_colunas_importacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_plantoes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('contrato com a exportação', () {
    test('todo campo da importação é uma coluna do relatório Plantões', () {
      for (final campo in CampoImportacao.values) {
        expect(colunasPlantoes, contains(campo.rotulo), reason: campo.name);
      }
    });

    test('cabeçalho exportado mapeia todos os campos na própria coluna', () {
      final mapa = mapearColunas(colunasPlantoes);
      for (final campo in CampoImportacao.values) {
        expect(mapa[campo], colunasPlantoes.indexOf(campo.rotulo));
      }
      // "Em aberto" é calculado: nunca é lido.
      expect(
        mapa.values,
        isNot(contains(colunasPlantoes.indexOf('Em aberto'))),
      );
    });
  });

  group('auto-mapeamento por similaridade', () {
    test('sinônimos de planilhas próprias', () {
      final mapa = mapearColunas([
        'Hospital',
        'Dia',
        'Honorário',
        'Turno',
        'Carga horária',
        'Valor pago',
        'Obs',
      ]);
      expect(mapa, {
        CampoImportacao.servico: 0,
        CampoImportacao.data: 1,
        CampoImportacao.valorEsperado: 2,
        CampoImportacao.tipoPlantao: 3,
        CampoImportacao.horas: 4,
        CampoImportacao.recebido: 5,
        CampoImportacao.observacoes: 6,
      });
    });

    test('sem diferenciar maiúsculas, acentos e pontuação', () {
      final mapa = mapearColunas(['  UNIDADE ', 'DATA', 'valor_previsto']);
      expect(mapa[CampoImportacao.servico], 0);
      expect(mapa[CampoImportacao.data], 1);
      expect(mapa[CampoImportacao.valorEsperado], 2);
    });

    test('nome que contém o sinônimo ("Valor do plantão (R\$)")', () {
      final mapa = mapearColunas([
        'Data do plantão',
        'Local de trabalho',
        r'Valor do plantão (R$)',
      ]);
      expect(mapa[CampoImportacao.data], 0);
      expect(mapa[CampoImportacao.servico], 1);
      expect(mapa[CampoImportacao.valorEsperado], 2);
    });

    test('nome exato vence o que só contém', () {
      final mapa = mapearColunas(['Valor recebido', 'Valor']);
      expect(mapa[CampoImportacao.recebido], 0);
      expect(mapa[CampoImportacao.valorEsperado], 1);
    });

    test('glosa contestada não vira glosa reconhecida', () {
      final mapa = mapearColunas(['Glosa contestada', 'Glosa']);
      expect(mapa[CampoImportacao.glosaContestada], 0);
      expect(mapa[CampoImportacao.glosaReconhecida], 1);
    });

    test('colunas que só parecem um campo ficam de fora', () {
      final mapa = mapearColunas([
        'Valor/hora',
        'Data de pagamento',
        'Saldo',
        'Em aberto',
      ]);
      expect(mapa, isEmpty);
    });

    test('a mesma coluna nunca vai para dois campos', () {
      final mapa = mapearColunas(['Data', 'Data']);
      expect(mapa, {CampoImportacao.data: 0});
    });
  });

  group('localizarCabecalho', () {
    test('primeira linha', () {
      final c = localizarCabecalho([
        ['Data', 'Serviço (local)', 'Valor esperado'],
      ]);
      expect(c.indiceLinha, 0);
      expect(c.reconhecidas.every((r) => !r.foiRenomeada), isTrue);
    });

    test('pula título e linhas vazias em cima', () {
      final c = localizarCabecalho([
        ['Meus plantões 2026'],
        [null, ''],
        ['Hospital', 'Data', 'Valor'],
      ]);
      expect(c.indiceLinha, 2);
      final hospital = c.reconhecidas.firstWhere(
        (r) => r.campo == CampoImportacao.servico,
      );
      expect(hospital.titulo, 'Hospital');
      expect(hospital.foiRenomeada, isTrue);
    });

    test('sem nenhuma coluna reconhecível: diz as três que faltam', () {
      expect(
        () => localizarCabecalho([
          ['Nome', 'Telefone'],
        ]),
        throwsA(
          isA<PlanilhaInvalida>().having(
            (e) => e.mensagem,
            'mensagem',
            startsWith(
              'Não encontramos as colunas Data, Serviço (local) e '
              'Valor esperado',
            ),
          ),
        ),
      );
    });

    test('faltando só uma: diz qual', () {
      expect(
        () => localizarCabecalho([
          ['Data', 'Hospital'],
        ]),
        throwsA(
          isA<PlanilhaInvalida>().having(
            (e) => e.mensagem,
            'mensagem',
            startsWith('Não encontramos a coluna Valor esperado'),
          ),
        ),
      );
    });

    test('cabeçalho abaixo da 10ª linha não vale', () {
      expect(
        () => localizarCabecalho([
          for (var i = 0; i < 10; i++) ['título $i'],
          ['Data', 'Hospital', 'Valor'],
        ]),
        throwsA(isA<PlanilhaInvalida>()),
      );
    });

    test('planilha vazia', () {
      expect(
        () => localizarCabecalho([
          [null, ' '],
        ]),
        throwsA(
          isA<PlanilhaInvalida>().having(
            (e) => e.mensagem,
            'mensagem',
            'A planilha está vazia.',
          ),
        ),
      );
    });
  });
}
