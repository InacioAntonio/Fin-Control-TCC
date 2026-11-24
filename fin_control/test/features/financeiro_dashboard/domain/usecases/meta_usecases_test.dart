import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/excluir_meta_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/salvar_meta_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockRepo extends Mock implements IFinanceiroDashboardRepository {}

void main() {
  late MockRepo repo;

  setUp(() {
    repo = MockRepo();
    when(
      () => repo.criarMeta(
        usuarioId: any(named: 'usuarioId'),
        mes: any(named: 'mes'),
        ano: any(named: 'ano'),
        valorMeta: any(named: 'valorMeta'),
        percentualAlerta: any(named: 'percentualAlerta'),
        nome: any(named: 'nome'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => repo.atualizarMeta(
        id: any(named: 'id'),
        valorMeta: any(named: 'valorMeta'),
        percentualAlerta: any(named: 'percentualAlerta'),
        nome: any(named: 'nome'),
      ),
    ).thenAnswer((_) async {});
    when(() => repo.excluirMeta(any())).thenAnswer((_) async {});
  });

  group('SalvarMetaUseCase', () {
    test('sem id cria uma meta nova (várias por mês são permitidas)', () async {
      final useCase = SalvarMetaUseCase(repo);

      await useCase(
        usuarioId: 'u1',
        mes: 10,
        ano: 2026,
        valorMeta: 5000,
        percentualAlerta: 80,
        nome: 'Reserva',
      );
      await useCase(
        usuarioId: 'u1',
        mes: 10,
        ano: 2026,
        valorMeta: 2000,
        percentualAlerta: 90,
        nome: 'Congresso',
      );

      verify(
        () => repo.criarMeta(
          usuarioId: 'u1',
          mes: 10,
          ano: 2026,
          valorMeta: 5000,
          percentualAlerta: 80,
          nome: 'Reserva',
        ),
      ).called(1);
      verify(
        () => repo.criarMeta(
          usuarioId: 'u1',
          mes: 10,
          ano: 2026,
          valorMeta: 2000,
          percentualAlerta: 90,
          nome: 'Congresso',
        ),
      ).called(1);
      verifyNever(
        () => repo.atualizarMeta(
          id: any(named: 'id'),
          valorMeta: any(named: 'valorMeta'),
          percentualAlerta: any(named: 'percentualAlerta'),
          nome: any(named: 'nome'),
        ),
      );
    });

    test('com id atualiza a meta existente e não cria outra', () async {
      await SalvarMetaUseCase(repo)(
        id: 'meta-1',
        usuarioId: 'u1',
        mes: 10,
        ano: 2026,
        valorMeta: 6000,
        percentualAlerta: 85,
        nome: 'Reserva maior',
      );

      verify(
        () => repo.atualizarMeta(
          id: 'meta-1',
          valorMeta: 6000,
          percentualAlerta: 85,
          nome: 'Reserva maior',
        ),
      ).called(1);
      verifyNever(
        () => repo.criarMeta(
          usuarioId: any(named: 'usuarioId'),
          mes: any(named: 'mes'),
          ano: any(named: 'ano'),
          valorMeta: any(named: 'valorMeta'),
          percentualAlerta: any(named: 'percentualAlerta'),
          nome: any(named: 'nome'),
        ),
      );
    });
  });

  test('ExcluirMetaUseCase exclui pelo id', () async {
    await ExcluirMetaUseCase(repo)('meta-1');

    verify(() => repo.excluirMeta('meta-1')).called(1);
  });
}
