import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';
import 'package:fin_control/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_out_usecase.dart';

import 'package:fin_control/features/despesas/domain/repositories/categoria_despesa_repository.dart';
import 'package:fin_control/features/despesas/data/repositories/supabase_categoria_repository.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/create_categoria_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/delete_categoria_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/inicializar_categorias_padrao_usecase.dart';

import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';
import 'package:fin_control/features/despesas/data/repositories/despesa_repository_impl.dart';
import 'package:fin_control/features/despesas/domain/usecases/listar_despesas_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/criar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/atualizar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/deletar_despesa_usecase.dart';

import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/data/repositories/supabase_tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';

final getIt = GetIt.instance;

void setupDependencies() {
  // Inicialização do SupabaseClient
  getIt.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);

  // Repositórios
  // --- Repositories ---
  getIt.registerLazySingleton<AuthRepository>(
    () => SupabaseAuthRepository(getIt<SupabaseClient>()),
  );

  getIt.registerLazySingleton<CategoriaDespesaRepository>(
    () => SupabaseCategoriaRepository(getIt<SupabaseClient>()),
  );

  getIt.registerLazySingleton<TipoServicoRepository>(
    () => SupabaseTipoServicoRepository(getIt<SupabaseClient>()),
  );

  getIt.registerLazySingleton<IDespesaRepository>(
    () => DespesaRepositoryImpl(getIt<SupabaseClient>()),
  );

  // --- UseCases ---
  // Auth
  getIt.registerLazySingleton(() => SignInUseCase(getIt<AuthRepository>()));
  getIt.registerLazySingleton(() => SignUpUseCase(getIt<AuthRepository>()));
  getIt.registerLazySingleton(() => SignOutUseCase(getIt<AuthRepository>()));

  // Categorias
  getIt.registerLazySingleton(
    () => GetCategoriasUseCase(getIt<CategoriaDespesaRepository>()),
  );
  getIt.registerLazySingleton(
    () => CreateCategoriaUseCase(getIt<CategoriaDespesaRepository>()),
  );
  getIt.registerLazySingleton(
    () => DeleteCategoriaUseCase(getIt<CategoriaDespesaRepository>()),
  );
  getIt.registerLazySingleton(
    () =>
        InicializarCategoriasPadraoUseCase(getIt<CategoriaDespesaRepository>()),
  );

  // Tipos Serviço
  getIt.registerLazySingleton(
    () => GetTiposServicoUseCase(getIt<TipoServicoRepository>()),
  );
  getIt.registerLazySingleton(
    () => CreateTipoServicoUseCase(getIt<TipoServicoRepository>()),
  );
  getIt.registerLazySingleton(
    () => UpdateTipoServicoUseCase(getIt<TipoServicoRepository>()),
  );
  getIt.registerLazySingleton(
    () => DeleteTipoServicoUseCase(getIt<TipoServicoRepository>()),
  );

  // Despesas
  getIt.registerLazySingleton(
    () => ListarDespesasUseCase(getIt<IDespesaRepository>()),
  );
  getIt.registerLazySingleton(
    () => CriarDespesaUseCase(getIt<IDespesaRepository>()),
  );
  getIt.registerLazySingleton(
    () => AtualizarDespesaUseCase(getIt<IDespesaRepository>()),
  );
  getIt.registerLazySingleton(
    () => DeletarDespesaUseCase(getIt<IDespesaRepository>()),
  );
}
