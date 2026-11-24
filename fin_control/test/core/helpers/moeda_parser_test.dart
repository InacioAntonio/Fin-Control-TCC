import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/core/helpers/moeda_parser.dart';

void main() {
  group('MoedaParser', () {
    test('deve retornar 0 para string vazia ou nula', () {
      expect(parseMoeda(''), 0.0);
      expect(parseMoeda('   '), 0.0);
      expect(tryParseMoeda(''), isNull);
    });

    test('deve converter valores simples inteiros e decimais', () {
      expect(parseMoeda('100'), 100.0);
      expect(parseMoeda('120.50'), 120.50);
      expect(parseMoeda('120,50'), 120.50);
    });

    test('deve tratar formato brasileiro com milhares e centavos', () {
      expect(parseMoeda('1.200,50'), 1200.50);
      expect(parseMoeda('12.500,00'), 12500.00);
      expect(parseMoeda('1.000.000,00'), 1000000.00);
    });

    test('deve tratar formato com símbolo R\$ e espaços', () {
      expect(parseMoeda('R\$ 1.250,75'), 1250.75);
      expect(parseMoeda('R\$  300,00'), 300.00);
    });

    test('deve retornar null no tryParseMoeda para texto sem dígitos', () {
      expect(tryParseMoeda('abc'), isNull);
      expect(tryParseMoeda('R\$ '), isNull);
    });
  });

  group('formatarMoedaCampo', () {
    test('usa vírgula decimal e ponto de milhar (pt-BR)', () {
      expect(formatarMoedaCampo(1234.5), '1.234,50');
      expect(formatarMoedaCampo(0), '0,00');
      expect(formatarMoedaCampo(150), '150,00');
      expect(formatarMoedaCampo(1000000), '1.000.000,00');
    });

    test('o texto formatado volta ao mesmo valor pelo parser', () {
      for (final v in [0.0, 0.5, 99.99, 1200.0, 1234.56, 1000000.0]) {
        expect(parseMoeda(formatarMoedaCampo(v)), v);
      }
    });
  });
}
