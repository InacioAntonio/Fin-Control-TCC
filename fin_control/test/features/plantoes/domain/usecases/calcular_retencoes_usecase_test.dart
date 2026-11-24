import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/vinculo.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_retencoes_usecase.dart';

void main() {
  late CalcularRetencoesUseCase useCase;

  setUp(() {
    useCase = const CalcularRetencoesUseCase();
  });

  group('CalcularRetencoesUseCase', () {
    test('retorna valor integral quando vinculo e nulo', () {
      final res = useCase(valorBruto: 1500.0, vinculo: null);

      expect(res.valorBruto, 1500.0);
      expect(res.retencaoTotal, 0.0);
      expect(res.valorLiquido, 1500.0);
    });

    test('calcula retencoes de PJ Simples Nacional (ex: ISS 5%, IR 0%)', () {
      const vinculo = Vinculo(
        id: 'v1',
        usuarioId: 'u1',
        hospitalId: 'h1',
        tipo: TipoVinculo.pj,
        regimeTributario: 'SIMPLES',
        aliquotaIss: 5.0,
      );

      final res = useCase(valorBruto: 2000.0, vinculo: vinculo);

      expect(res.valorBruto, 2000.0);
      expect(res.retencaoIss, 100.0); // 5% de 2000
      expect(res.retencaoIr, 0.0);
      expect(res.retencaoTotal, 100.0);
      expect(res.valorLiquido, 1900.0);
    });

    test(
      'calcula retencoes de RPA / Autônomo com multiplas aliquotas (ISS 5%, IR 15%, INSS 11%)',
      () {
        const vinculo = Vinculo(
          id: 'v2',
          usuarioId: 'u1',
          hospitalId: 'h1',
          tipo: TipoVinculo.rpa,
          aliquotaIss: 5.0,
          aliquotaIr: 15.0,
          aliquotaInss: 11.0,
        );

        final res = useCase(valorBruto: 1000.0, vinculo: vinculo);

        expect(res.valorBruto, 1000.0);
        expect(res.retencaoIss, 50.0); // 5%
        expect(res.retencaoIr, 150.0); // 15%
        expect(res.retencaoInss, 110.0); // 11%
        expect(res.retencaoTotal, 310.0); // 31%
        expect(res.valorLiquido, 690.0);
      },
    );

    test('retorna zero quando valor bruto e zero ou negativo', () {
      const vinculo = Vinculo(
        id: 'v1',
        usuarioId: 'u1',
        hospitalId: 'h1',
        tipo: TipoVinculo.pj,
        aliquotaIss: 5.0,
      );

      final res = useCase(valorBruto: 0.0, vinculo: vinculo);

      expect(res.valorBruto, 0.0);
      expect(res.retencaoTotal, 0.0);
      expect(res.valorLiquido, 0.0);
    });
  });
}
