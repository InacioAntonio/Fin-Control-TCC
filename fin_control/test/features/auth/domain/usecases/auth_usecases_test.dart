import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_up_usecase.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository mockRepository;
  late SignInUseCase signInUseCase;
  late SignUpUseCase signUpUseCase;

  setUp(() {
    mockRepository = MockAuthRepository();
    signInUseCase = SignInUseCase(mockRepository);
    signUpUseCase = SignUpUseCase(mockRepository);
  });

  final tUser = const Usuario(id: '1', email: 'test@test.com', nome: 'John');

  group('Auth UseCases', () {
    test('SignInUseCase deve chamar o repositório corretamente', () async {
      when(
        () => mockRepository.signIn(email: 'test@test.com', senha: '123'),
      ).thenAnswer((_) async => tUser);

      await signInUseCase(email: 'test@test.com', senha: '123');

      verify(
        () => mockRepository.signIn(email: 'test@test.com', senha: '123'),
      ).called(1);
    });

    test('SignUpUseCase deve chamar o repositório corretamente', () async {
      when(
        () => mockRepository.signUp(
          email: 'test@test.com',
          senha: '123',
          nome: 'John',
        ),
      ).thenAnswer((_) async => tUser);

      await signUpUseCase(email: 'test@test.com', senha: '123', nome: 'John');

      verify(
        () => mockRepository.signUp(
          email: 'test@test.com',
          senha: '123',
          nome: 'John',
        ),
      ).called(1);
    });
  });
}
