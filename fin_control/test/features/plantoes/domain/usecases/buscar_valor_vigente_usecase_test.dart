import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/tabela_valor.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_valor_vigente_usecase.dart';

void main() {
  late BuscarValorVigenteUseCase useCase;

  setUp(() {
    useCase = const BuscarValorVigenteUseCase();
  });

  final tabelaExemplo = [
    TabelaValor(
      id: 't1',
      usuarioId: 'u1',
      hospitalId: 'h1',
      turno: TurnoPlantao.diurno,
      diaTipo: DiaTipo.util,
      modalidade: ModalidadePlantao.presencial,
      valorHora: 120.0,
      vigenciaInicio: DateTime(2024, 1, 1),
      vigenciaFim: DateTime(2024, 6, 30),
    ),
    TabelaValor(
      id: 't2',
      usuarioId: 'u1',
      hospitalId: 'h1',
      turno: TurnoPlantao.diurno,
      diaTipo: DiaTipo.util,
      modalidade: ModalidadePlantao.presencial,
      valorHora: 140.0, // Reajuste de contrato a partir de 01/07/2024
      vigenciaInicio: DateTime(2024, 7, 1),
    ),
    TabelaValor(
      id: 't3',
      usuarioId: 'u1',
      hospitalId: 'h1',
      turno: TurnoPlantao.noturno,
      diaTipo: DiaTipo.fimDeSemana,
      modalidade: ModalidadePlantao.presencial,
      valorHora: 180.0,
      vigenciaInicio: DateTime(2024, 1, 1),
    ),
    TabelaValor(
      id: 't4',
      usuarioId: 'u1',
      hospitalId: 'h1',
      turno: TurnoPlantao.diurno,
      diaTipo: DiaTipo.feriado,
      modalidade: ModalidadePlantao.presencial,
      valorHora: 200.0,
      vigenciaInicio: DateTime(2024, 1, 1),
    ),
  ];

  group('BuscarValorVigenteUseCase', () {
    test(
      'encontra valor no primeiro semestre antes do reajuste contratual',
      () {
        final valor = useCase(
          tabela: tabelaExemplo,
          turno: TurnoPlantao.diurno,
          diaTipo: DiaTipo.util,
          modalidade: ModalidadePlantao.presencial,
          data: DateTime(2024, 3, 15),
        );

        expect(valor, 120.0);
      },
    );

    test('encontra novo valor reajustado no segundo semestre', () {
      final valor = useCase(
        tabela: tabelaExemplo,
        turno: TurnoPlantao.diurno,
        diaTipo: DiaTipo.util,
        modalidade: ModalidadePlantao.presencial,
        data: DateTime(2024, 8, 10),
      );

      expect(valor, 140.0);
    });

    test('encontra valor específico de plantão noturno em fim de semana', () {
      final valor = useCase(
        tabela: tabelaExemplo,
        turno: TurnoPlantao.noturno,
        diaTipo: DiaTipo.fimDeSemana,
        modalidade: ModalidadePlantao.presencial,
        data: DateTime(2024, 10, 19),
      );

      expect(valor, 180.0);
    });

    test('encontra valor diferenciado de feriado', () {
      final valor = useCase(
        tabela: tabelaExemplo,
        turno: TurnoPlantao.diurno,
        diaTipo: DiaTipo.feriado,
        modalidade: ModalidadePlantao.presencial,
        data: DateTime(2024, 12, 25),
      );

      expect(valor, 200.0);
    });

    test(
      'retorna null caso nao haja valores vigentes cadastrados para a data',
      () {
        final valor = useCase(
          tabela: tabelaExemplo,
          turno: TurnoPlantao.noturno,
          diaTipo: DiaTipo.util,
          modalidade: ModalidadePlantao.sobreaviso,
          data: DateTime(2023, 1, 1), // Antes de qualquer vigência
        );

        expect(valor, isNull);
      },
    );
  });
}
