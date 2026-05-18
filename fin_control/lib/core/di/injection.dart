import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';
import 'package:fin_control/features/auth/data/repositories/supabase_auth_repository.dart';

final getIt = GetIt.instance;

void setupDependencies() {
  // Inicialização do SupabaseClient
  getIt.registerLazySingleton<SupabaseClient>(() => Supabase.instance.client);
  
  // Repositórios
  getIt.registerLazySingleton<AuthRepository>(
    () => SupabaseAuthRepository(getIt<SupabaseClient>()),
  );
}
