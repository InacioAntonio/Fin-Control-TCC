import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/tabela_valor.dart';
import 'package:fin_control/features/plantoes/domain/usecases/classificar_dia_usecase.dart';

void main() {
  late ClassificarDiaUseCase useCase;

  setUp(() {
    useCase = const ClassificarDiaUseCase();
  });

  group('ClassificarDiaUseCase', () {
    test('classifica corretamente dia útil comum', () {
      // 16/10/2024 é quarta-feira
      final data = DateTime(2024, 10, 16);
      expect(useCase(data), DiaTipo.util);
    });

    test('classifica corretamente sábado como fim de semana', () {
      // 19/10/2024 é sábado
      final data = DateTime(2024, 10, 19);
      expect(useCase(data), DiaTipo.fimDeSemana);
    });

    test('classifica corretamente domingo como fim de semana', () {
      // 20/10/2024 é domingo
      final data = DateTime(2024, 10, 20);
      expect(useCase(data), DiaTipo.fimDeSemana);
    });

    test('classifica feriados nacionais fixos', () {
      // 01/01 - Confraternização
      expect(useCase(DateTime(2024, 1, 1)), DiaTipo.feriado);
      // 21/04 - Tiradentes
      expect(useCase(DateTime(2024, 4, 21)), DiaTipo.feriado);
      // 01/05 - Dia do Trabalho
      expect(useCase(DateTime(2024, 5, 1)), DiaTipo.feriado);
      // 07/09 - Independência
      expect(useCase(DateTime(2024, 9, 7)), DiaTipo.feriado);
      // 12/10 - Aparecida
      expect(useCase(DateTime(2024, 10, 12)), DiaTipo.feriado);
      // 02/11 - Finados
      expect(useCase(DateTime(2024, 11, 2)), DiaTipo.feriado);
      // 15/11 - Proclamação da República
      expect(useCase(DateTime(2024, 11, 15)), DiaTipo.feriado);
      // 20/11 - Consciência Negra
      expect(useCase(DateTime(2024, 11, 20)), DiaTipo.feriado);
      // 25/12 - Natal
      expect(useCase(DateTime(2024, 12, 25)), DiaTipo.feriado);
    });

    test(
      'classifica feriados móveis calculados (Ex: Sexta-Feira Santa em 2024)',
      () {
        // Em 2024, a Páscoa foi em 31/03/2024, Sexta-Feira Santa foi em 29/03/2024
        expect(useCase(DateTime(2024, 3, 29)), DiaTipo.feriado);
        // Corpus Christi em 2024 foi em 30/05/2024
        expect(useCase(DateTime(2024, 5, 30)), DiaTipo.feriado);
      },
    );
  });
}
