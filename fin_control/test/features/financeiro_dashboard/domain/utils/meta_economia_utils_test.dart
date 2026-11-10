import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/entities/meta_economia.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/utils/meta_economia_utils.dart';

void main() {
  group('MetaEconomiaUtils', () {
    test('deve possuir constantes matemáticas bem definidas', () {
      expect(MetaEconomiaUtils.valorMinimo, 0.0);
      expect(MetaEconomiaUtils.progressoMinimo, 0.0);
      expect(MetaEconomiaUtils.progressoMaximo, 1.0);
      expect(MetaEconomiaUtils.percentualMinimo, 0.0);
      expect(MetaEconomiaUtils.percentualMaximo, 100.0);
      expect(MetaEconomiaUtils.multiplicadorPercentual, 100.0);
    });

    group('calcularProgresso', () {
      test('retorna progressoMinimo se valorMeta for zero ou negativo', () {
        expect(
          MetaEconomiaUtils.calcularProgresso(
            valorMeta: 0.0,
            economiaAtual: 100.0,
          ),
          MetaEconomiaUtils.progressoMinimo,
        );
        expect(
          MetaEconomiaUtils.calcularProgresso(
            valorMeta: -500.0,
            economiaAtual: 100.0,
          ),
          MetaEconomiaUtils.progressoMinimo,
        );
      });

      test('retorna progressoMinimo se economiaAtual for negativa', () {
        expect(
          MetaEconomiaUtils.calcularProgresso(
            valorMeta: 1000.0,
            economiaAtual: -200.0,
          ),
          MetaEconomiaUtils.progressoMinimo,
        );
      });

      test('retorna fração proporcional correta para progresso parcial', () {
        expect(
          MetaEconomiaUtils.calcularProgresso(
            valorMeta: 1000.0,
            economiaAtual: 500.0,
          ),
          0.5,
        );
        expect(
          MetaEconomiaUtils.calcularProgresso(
            valorMeta: 2000.0,
            economiaAtual: 500.0,
          ),
          0.25,
        );
      });

      test(
        'limita o progresso ao máximo (1.0) se a economia superar a meta',
        () {
          expect(
            MetaEconomiaUtils.calcularProgresso(
              valorMeta: 1000.0,
              economiaAtual: 1500.0,
            ),
            MetaEconomiaUtils.progressoMaximo,
          );
        },
      );
    });

    group('calcularPercentual', () {
      test('retorna 0.0 se valorMeta for <= 0', () {
        expect(
          MetaEconomiaUtils.calcularPercentual(
            valorMeta: 0.0,
            economiaAtual: 500.0,
          ),
          0.0,
        );
      });

      test('retorna percentual correto entre 0% e 100%', () {
        expect(
          MetaEconomiaUtils.calcularPercentual(
            valorMeta: 1000.0,
            economiaAtual: 750.0,
          ),
          75.0,
        );
        expect(
          MetaEconomiaUtils.calcularPercentual(
            valorMeta: 2000.0,
            economiaAtual: 2000.0,
          ),
          100.0,
        );
      });

      test(
        'limita percentual ao máximo de 100% mesmo com economia excedente',
        () {
          expect(
            MetaEconomiaUtils.calcularPercentual(
              valorMeta: 1000.0,
              economiaAtual: 2500.0,
            ),
            100.0,
          );
        },
      );
    });

    group('calcularValorFaltante', () {
      test('calcula corretamente o saldo restante quando abaixo da meta', () {
        expect(
          MetaEconomiaUtils.calcularValorFaltante(
            valorMeta: 1500.0,
            economiaAtual: 1000.0,
          ),
          500.0,
        );
      });

      test('retorna 0.0 quando a meta foi atingida ou superada', () {
        expect(
          MetaEconomiaUtils.calcularValorFaltante(
            valorMeta: 1000.0,
            economiaAtual: 1000.0,
          ),
          0.0,
        );
        expect(
          MetaEconomiaUtils.calcularValorFaltante(
            valorMeta: 1000.0,
            economiaAtual: 1200.0,
          ),
          0.0,
        );
      });
    });

    group('calcularMetricas', () {
      test(
        'consolida progresso, percentual e valorFaltante em uma única chamada',
        () {
          final metricas = MetaEconomiaUtils.calcularMetricas(
            valorMeta: 2000.0,
            economiaAtual: 1000.0,
          );

          expect(metricas.progresso, 0.5);
          expect(metricas.percentual, 50.0);
          expect(metricas.valorFaltante, 1000.0);
        },
      );
    });

    group('Integração com entidade MetaEconomia', () {
      const meta = MetaEconomia(
        id: '1',
        usuarioId: 'user_1',
        mes: 10,
        ano: 2026,
        valorMeta: 1000.0,
        percentualAlerta: 80,
        nome: 'Reserva de Emergência',
      );

      test('percentualAtingido utiliza MetaEconomiaUtils', () {
        expect(meta.percentualAtingido(500.0), 50.0);
        expect(meta.percentualAtingido(1000.0), 100.0);
      });

      test(
        'statusAlerta classifica atingida, alerta e noCaminho corretamente',
        () {
          expect(meta.statusAlerta(500.0), MetaStatus.noCaminho);
          expect(meta.statusAlerta(800.0), MetaStatus.alerta);
          expect(meta.statusAlerta(950.0), MetaStatus.alerta);
          expect(meta.statusAlerta(1000.0), MetaStatus.atingida);
          expect(meta.statusAlerta(1500.0), MetaStatus.atingida);
        },
      );
    });
  });
}
