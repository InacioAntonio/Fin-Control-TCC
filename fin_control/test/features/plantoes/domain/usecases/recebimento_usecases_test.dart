import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';

class MockRecebimentoRepository extends Mock
    implements IRecebimentoRepository {}

class FakeRecebimento extends Fake implements Recebimento {}

void main() {
  late MockRecebimentoRepository repo;

  const tipo = TipoServico(
    id: 't1',
    usuarioId: 'u1',
    nome: 'UTI',
    valorServico: 0,
  );

  Servico plantao({StatusServico status = StatusServico.pendente}) => Servico(
    id: 's1',
    usuarioId: 'u1',
    tipo: tipo,
    data: DateTime(2026, 10, 28),
    mesCompetencia: DateTime(2026, 11),
    valorHora: 900,
    quantidade: 1,
    valorRecebidoReal: 0,
    status: status,
  );

  setUpAll(() => registerFallbackValue(FakeRecebimento()));

  setUp(() {
    repo = MockRecebimentoRepository();
    when(() => repo.criar(any())).thenAnswer((_) async {});
    when(() => repo.atualizar(any())).thenAnswer((_) async {});
    when(() => repo.excluir(any())).thenAnswer((_) async {});
  });

  group('RegistrarRecebimentoUseCase', () {
    test(
      'grava com data de hoje e competência do plantão por padrão',
      () async {
        await RegistrarRecebimentoUseCase(repo)(
          servico: plantao(),
          valorRecebido: 500,
        );

        final r =
            verify(() => repo.criar(captureAny())).captured.single
                as Recebimento;
        expect(r.servicoId, 's1');
        expect(r.valorRecebido, 500);
        expect(r.competencia, DateTime(2026, 11));
        final hoje = DateTime.now();
        expect(r.dataPagamento!.year, hoje.year);
        expect(r.dataPagamento!.month, hoje.month);
        expect(r.dataPagamento!.day, hoje.day);
      },
    );

    test('plantão cancelado não aceita pagamento', () async {
      expect(
        () => RegistrarRecebimentoUseCase(repo)(
          servico: plantao(status: StatusServico.cancelado),
          valorRecebido: 100,
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => repo.criar(any()));
    });

    test('contestada sem motivo não grava', () async {
      expect(
        () => RegistrarRecebimentoUseCase(repo)(
          servico: plantao(),
          valorRecebido: 800,
          valorGlosa: 100,
          situacaoGlosa: SituacaoGlosa.contestada,
        ),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => repo.criar(any()));
    });

    test('motivo só é gravado quando a glosa é contestada', () async {
      await RegistrarRecebimentoUseCase(repo)(
        servico: plantao(),
        valorRecebido: 800,
        valorGlosa: 100,
        situacaoGlosa: SituacaoGlosa.reconhecida,
        motivoGlosa: 'sobra de texto',
      );
      final r =
          verify(() => repo.criar(captureAny())).captured.single as Recebimento;
      expect(r.motivoGlosa, isNull);
    });
  });

  group('EditarRecebimentoUseCase', () {
    final base = Recebimento(
      id: 'r1',
      servicoId: 's1',
      valorRecebido: 500,
      competencia: DateTime(2026, 11),
    );

    test('valida e atualiza', () async {
      await EditarRecebimentoUseCase(repo)(base);
      verify(() => repo.atualizar(base)).called(1);
    });

    test('valor e glosa zerados não atualiza', () {
      final zerado = Recebimento(
        id: 'r1',
        servicoId: 's1',
        valorRecebido: 0,
        competencia: DateTime(2026, 11),
      );
      expect(
        () => EditarRecebimentoUseCase(repo)(zerado),
        throwsA(isA<Exception>()),
      );
      verifyNever(() => repo.atualizar(any()));
    });
  });

  test('ExcluirRecebimentoUseCase chama o repositório', () async {
    await ExcluirRecebimentoUseCase(repo)('r1');
    verify(() => repo.excluir('r1')).called(1);
  });

  test('ObterRecebimentosDoMesUseCase repassa usuário e mês', () async {
    when(
      () => repo.listarPorCompetencia('u1', DateTime(2026, 11)),
    ).thenAnswer((_) async => []);
    await ObterRecebimentosDoMesUseCase(repo)(
      'u1',
      mesReferencia: DateTime(2026, 11),
    );
    verify(() => repo.listarPorCompetencia('u1', DateTime(2026, 11))).called(1);
  });
}
