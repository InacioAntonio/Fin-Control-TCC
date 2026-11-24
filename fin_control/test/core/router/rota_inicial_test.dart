import 'package:fin_control/core/router/app_router.dart';
import 'package:fin_control/core/router/rota_inicial.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockGetUsuarioAtualUseCase extends Mock
    implements GetUsuarioAtualUseCase {}

void main() {
  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;

  setUp(() => mockGetUsuarioAtual = MockGetUsuarioAtualUseCase());

  group('resolverRotaInicial (auto-login)', () {
    test('com sessão válida abre o dashboard', () async {
      when(() => mockGetUsuarioAtual()).thenAnswer(
        (_) async => const Usuario(id: '1', email: 'a@test.com', nome: 'Ana'),
      );

      expect(
        await resolverRotaInicial(mockGetUsuarioAtual),
        AppRoutes.dashboard,
      );
    });

    test('sem sessão abre o login', () async {
      when(() => mockGetUsuarioAtual()).thenAnswer((_) async => null);

      expect(await resolverRotaInicial(mockGetUsuarioAtual), AppRoutes.login);
    });

    test('falha ao consultar a sessão cai no login', () async {
      when(() => mockGetUsuarioAtual()).thenThrow(Exception('falha'));

      expect(await resolverRotaInicial(mockGetUsuarioAtual), AppRoutes.login);
    });
  });
}
