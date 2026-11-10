import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/contestar_divergencia_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}

void main() {
  late MockServicoRepository repo;
  late ContestarDivergenciaUseCase useCase;

  setUp(() {
    repo = MockServicoRepository();
    useCase = ContestarDivergenciaUseCase(repo);
  });

  test('persiste o motivo (trim) no repositório', () async {
    when(
      () => repo.registrarContestacao(
        servicoId: any(named: 'servicoId'),
        motivo: any(named: 'motivo'),
      ),
    ).thenAnswer((_) async {});

    await useCase(servicoId: 's1', motivo: '  Glosa indevida  ');

    verify(
      () =>
          repo.registrarContestacao(servicoId: 's1', motivo: 'Glosa indevida'),
    ).called(1);
  });

  test('rejeita motivo vazio sem chamar o repositório', () {
    expect(() => useCase(servicoId: 's1', motivo: '   '), throwsArgumentError);
    verifyNever(
      () => repo.registrarContestacao(
        servicoId: any(named: 'servicoId'),
        motivo: any(named: 'motivo'),
      ),
    );
  });
}
