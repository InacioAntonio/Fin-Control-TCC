import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/totais_despesas.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/montar_tabela_despesas.dart';
import 'package:flutter_test/flutter_test.dart';

const _combustivel = CategoriaDespesa(id: 'c1', nome: 'Combustível');
const _aluguel = CategoriaDespesa(id: 'c2', nome: 'Aluguel consultório');

Despesa _d(
  String id,
  CategoriaDespesa c,
  double valor,
  DateTime data, {
  String desc = 'x',
}) => Despesa(
  id: id,
  usuarioId: 'u',
  categoria: c,
  descricao: desc,
  valor: valor,
  data: data,
);

FiltroExportacao _filtro({
  DateTime? de,
  DateTime? ate,
  Map<String, String> categorias = const {},
}) => FiltroExportacao(
  relatorio: TipoRelatorio.despesas,
  mesInicial: de ?? DateTime(2026, 10),
  mesFinal: ate ?? de ?? DateTime(2026, 10),
  formato: FormatoArquivo.csv,
  categorias: categorias,
);

void main() {
  final despesas = [
    _d('2', _aluguel, 800, DateTime(2026, 10, 10), desc: 'Sala 3'),
    _d('1', _combustivel, 400, DateTime(2026, 10, 2), desc: 'Gasolina'),
    _d('3', _combustivel, 150.5, DateTime(2026, 11, 1)),
  ];

  test('cabeçalho exatamente como na spec', () {
    expect(colunasDespesas, ['Data', 'Categoria', 'Descrição', 'Valor']);
  });

  test('melhor caso: linhas por data, tipos certos e Total', () {
    final t = montarTabelaDespesas(despesas, _filtro());

    expect(t.nome, 'Despesas');
    expect(t.linhas, [
      [
        CelulaData(DateTime(2026, 10, 2)),
        const CelulaTexto('Combustível'),
        const CelulaTexto('Gasolina'),
        CelulaMoeda(400),
      ],
      [
        CelulaData(DateTime(2026, 10, 10)),
        const CelulaTexto('Aluguel consultório'),
        const CelulaTexto('Sala 3'),
        CelulaMoeda(800),
      ],
    ]);
    expect(t.total, [
      const CelulaTexto('Total'),
      const CelulaVazia(),
      const CelulaVazia(),
      CelulaMoeda(1200),
    ]);
  });

  test('invariante: Total == TotaisDespesas (mesma regra do app)', () {
    final doMes = despesas.where((d) => d.data.month == 10).toList();
    final t = montarTabelaDespesas(despesas, _filtro());
    expect(
      (t.total![3] as CelulaMoeda).valor,
      TotaisDespesas.calcular(doMes).total,
    );
  });

  test('filtro de categorias', () {
    final t = montarTabelaDespesas(
      despesas,
      _filtro(categorias: {'c1': 'Combustível'}),
    );
    expect(t.linhas.single[1], const CelulaTexto('Combustível'));
  });

  test(
    'mesmo nome em duas categorias (sistema + usuário): filtro pega as duas',
    () {
      const transporteSistema = CategoriaDespesa(id: 's', nome: 'Transporte');
      const transporteUsuario = CategoriaDespesa(id: 'u', nome: 'Transporte');
      final t = montarTabelaDespesas([
        _d('1', transporteSistema, 100, DateTime(2026, 10, 1)),
        _d('2', transporteUsuario, 50, DateTime(2026, 10, 2)),
        _d('3', _combustivel, 999, DateTime(2026, 10, 3)),
      ], _filtro(categorias: {'Transporte': 'Transporte'}));

      expect(t.linhas, hasLength(2));
      expect(t.total![3], CelulaMoeda(150));
    },
  );

  test('intervalo: inclui a despesa de novembro', () {
    final t = montarTabelaDespesas(despesas, _filtro(ate: DateTime(2026, 11)));
    expect(t.linhas, hasLength(3));
    expect(t.total![3], CelulaMoeda(1350.5));
  });

  test('descrição vazia vira célula vazia; texto sujo preservado', () {
    final t = montarTabelaDespesas([
      _d('a', _aluguel, 10, DateTime(2026, 10, 1), desc: '  '),
      _d('b', _aluguel, 10, DateTime(2026, 10, 2), desc: '=1+1; "x"'),
    ], _filtro());
    expect(t.linhas[0][2], const CelulaVazia());
    expect(t.linhas[1][2], const CelulaTexto('=1+1; "x"'));
  });

  test('mês sem despesas: só cabeçalho e Total zerado', () {
    final t = montarTabelaDespesas(despesas, _filtro(de: DateTime(2026, 12)));
    expect(t.linhas, isEmpty);
    expect(t.total![3], CelulaMoeda(0));
  });
}
