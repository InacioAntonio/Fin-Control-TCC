import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_horas_trabalhadas_usecase.dart';

void main() {
  late CalcularHorasTrabalhadasUseCase useCase;

  setUp(() {
    useCase = const CalcularHorasTrabalhadasUseCase();
  });

  group('CalcularHorasTrabalhadasUseCase', () {
    test(
      'calcula corretamente plantão diurno padrão no mesmo dia (07:00 as 19:00 = 12h)',
      () {
        final entrada = DateTime(2024, 10, 14, 7, 0);
        final saida = DateTime(2024, 10, 14, 19, 0);

        final resultado = useCase(entrada: entrada, saida: saida);

        expect(resultado, 12.0);
      },
    );

    test(
      'calcula corretamente plantão com fração de horas (08:00 as 14:30 = 6.5h)',
      () {
        final entrada = DateTime(2024, 10, 14, 8, 0);
        final saida = DateTime(2024, 10, 14, 14, 30);

        final resultado = useCase(entrada: entrada, saida: saida);

        expect(resultado, 6.5);
      },
    );

    test(
      'calcula corretamente plantão noturno com virada de dia/meia-noite (19:00 as 07:00 = 12h)',
      () {
        final entrada = DateTime(2024, 10, 14, 19, 0);
        final saida = DateTime(
          2024,
          10,
          14,
          7,
          0,
        ); // Hora menor no mesmo dia indica virada para o dia seguinte

        final resultado = useCase(entrada: entrada, saida: saida);

        expect(resultado, 12.0);
      },
    );

    test(
      'calcula corretamente plantão noturno com datas explícitas de dias diferentes (19:00 as 07:00)',
      () {
        final entrada = DateTime(2024, 10, 14, 19, 0);
        final saida = DateTime(2024, 10, 15, 7, 0);

        final resultado = useCase(entrada: entrada, saida: saida);

        expect(resultado, 12.0);
      },
    );

    test(
      'calcula plantão de 24h quando entrada e saída possuem mesmo horário',
      () {
        final entrada = DateTime(2024, 10, 14, 8, 0);
        final saida = DateTime(2024, 10, 14, 8, 0);

        final resultado = useCase(entrada: entrada, saida: saida);

        expect(resultado, 24.0);
      },
    );
  });
}
