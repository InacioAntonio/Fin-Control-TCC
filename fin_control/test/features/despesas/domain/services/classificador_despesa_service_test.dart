import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/despesas/domain/services/classificador_despesa_service.dart';

void main() {
  late ClassificadorDespesaService service;

  setUp(() {
    service = ClassificadorDespesaService();
  });

  group('ClassificadorDespesaService', () {
    test('deve classificar como Transporte quando descrição contem UBER', () {
      final categoria = service.classificar('Uber para o hospital');
      expect(categoria, 'Transporte');
    });

    test('deve classificar como Transporte quando descrição contem 99APP', () {
      final categoria = service.classificar('Corrida 99app');
      expect(categoria, 'Transporte');
    });

    test('deve classificar como Transporte quando descrição contem POSTO', () {
      final categoria = service.classificar('Abastecimento posto ipiranga');
      expect(categoria, 'Transporte');
    });

    test('deve classificar como Alimentação quando descrição contem IFOOD', () {
      final categoria = service.classificar('Pedido ifood mcdonalds');
      expect(categoria, 'Alimentação');
    });

    test(
      'deve classificar como Alimentação quando descrição contem RESTAURANTE',
      () {
        final categoria = service.classificar('Almoço restaurante por quilo');
        expect(categoria, 'Alimentação');
      },
    );

    test('deve classificar como Saúde quando descrição contem FARMÁCIA', () {
      final categoria = service.classificar('Compras farmácia pague menos');
      expect(categoria, 'Saúde');
    });

    test('deve classificar como Saúde quando descrição contem REMEDIO', () {
      final categoria = service.classificar('Remedio para dor de cabeça');
      expect(categoria, 'Saúde');
    });

    test('deve classificar como Lazer quando descrição contem CINEMA', () {
      final categoria = service.classificar('Ingresso cinema shopping');
      expect(categoria, 'Lazer');
    });

    test('deve classificar como Moradia quando descrição contem ALUGUEL', () {
      final categoria = service.classificar('Pagamento aluguel apartamento');
      expect(categoria, 'Moradia');
    });

    test('deve retornar Outros quando nenhuma palavra-chave é encontrada', () {
      final categoria = service.classificar('Compra diversa sem categoria');
      expect(categoria, 'Outros');
    });

    test('deve ser case insensitive', () {
      final categoria1 = service.classificar('UBER para o hospital');
      final categoria2 = service.classificar('uber para o hospital');
      final categoria3 = service.classificar('Uber Para O Hospital');

      expect(categoria1, 'Transporte');
      expect(categoria2, 'Transporte');
      expect(categoria3, 'Transporte');
    });
  });
}
