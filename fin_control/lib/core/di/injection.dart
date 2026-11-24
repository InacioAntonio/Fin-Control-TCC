import 'package:get_it/get_it.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:fin_control/features/plantoes/data/repositories/recebimento_repository_impl.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:fin_control/features/auth/domain/repositories/auth_repository.dart';
import 'package:fin_control/features/auth/data/repositories/supabase_auth_repository.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_in_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_up_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/sign_out_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/update_profile_usecase.dart';

import 'package:fin_control/features/despesas/domain/repositories/categoria_despesa_repository.dart';
import 'package:fin_control/features/despesas/data/repositories/supabase_categoria_repository.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/create_categoria_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/delete_categoria_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/inicializar_categorias_padrao_usecase.dart';

import 'package:fin_control/features/despesas/domain/repositories/i_despesa_repository.dart';
import 'package:fin_control/features/despesas/data/repositories/despesa_repository_impl.dart';
import 'package:fin_control/features/despesas/domain/usecases/listar_despesas_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/criar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/atualizar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/deletar_despesa_usecase.dart';

import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/data/repositories/servico_repository_impl.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_ultimos_plantoes_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/obter_plantoes_mensais_usecase.dart';

import 'package:fin_control/features/dashboard/domain/usecases/obter_resumo_financeiro_usecase.dart';

import 'package:fin_control/features/financeiro_dashboard/data/datasources/financeiro_dashboard_datasource.dart';
import 'package:fin_control/features/financeiro_dashboard/data/repositories/financeiro_dashboard_repository_impl.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/repositories/i_financeiro_dashboard_repository.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/buscar_dashboard_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/salvar_meta_usecase.dart';
import 'package:fin_control/features/financeiro_dashboard/domain/usecases/excluir_meta_usecase.dart';

import 'package:fin_control/core/services/notification_service.dart';

import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_despesas_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/gerar_relatorio_plantoes_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/comparar_meses_usecase.dart';
import 'package:fin_control/features/relatorios/data/codificadores/csv_codificador.dart';
import 'package:fin_control/features/relatorios/data/compartilhador_arquivo.dart';
import 'package:fin_control/features/relatorios/data/codificadores/xlsx_codificador.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/usecases/exportar_relatorio_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/montar_exportacao_usecase.dart';

import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/data/repositories/supabase_tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_por_tipo_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_divergencias_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_horas_trabalhadas_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/classificar_dia_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_retencoes_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_valor_vigente_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/validar_observacao_lgpd_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_conciliacao_mensal_usecase.dart';
import 'package:fin_control/features/plantoes/data/importacao/leitor_planilha_impl.dart';
import 'package:fin_control/features/plantoes/data/importacao/modelo_planilha_asset.dart';
import 'package:fin_control/features/plantoes/data/importacao/seletor_planilha.dart';
import 'package:fin_control/features/plantoes/domain/services/leitor_planilha.dart';
import 'package:fin_control/features/plantoes/domain/usecases/importacao_usecases.dart';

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

  getIt.registerLazySingleton<IServicoRepository>(
    () => ServicoRepositoryImpl(getIt<SupabaseClient>()),
  );
  getIt.registerLazySingleton<IRecebimentoRepository>(
    () => RecebimentoRepositoryImpl(getIt<SupabaseClient>()),
  );

  // --- UseCases ---
  // Auth
  getIt.registerLazySingleton(() => SignInUseCase(getIt<AuthRepository>()));
  getIt.registerLazySingleton(() => SignUpUseCase(getIt<AuthRepository>()));
  getIt.registerLazySingleton(() => SignOutUseCase(getIt<AuthRepository>()));
  getIt.registerLazySingleton(
    () => GetUsuarioAtualUseCase(getIt<AuthRepository>()),
  );
  getIt.registerLazySingleton(
    () => UpdateProfileUseCase(getIt<AuthRepository>()),
  );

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
    () => ObterDespesasMensaisUseCase(getIt<ListarDespesasUseCase>()),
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

  // Plantões
  getIt.registerLazySingleton(
    () => BuscarServicosUseCase(getIt<IServicoRepository>()),
  );
  getIt.registerLazySingleton(
    () => BuscarUltimosPlantoesUseCase(getIt<IServicoRepository>()),
  );
  getIt.registerLazySingleton(
    () => ObterPlantoesMensaisUseCase(getIt<BuscarServicosUseCase>()),
  );
  getIt.registerLazySingleton(
    () => BuscarPendentesUseCase(getIt<IServicoRepository>()),
  );
  getIt.registerLazySingleton(
    () => BuscarPendentesPorTipoUseCase(getIt<IServicoRepository>()),
  );
  getIt.registerLazySingleton(
    () => RegistrarPlantaoUseCase(getIt<IServicoRepository>()),
  );
  getIt.registerLazySingleton(
    () => RegistrarRecebimentoUseCase(getIt<IRecebimentoRepository>()),
  );
  getIt.registerLazySingleton(
    () => EditarRecebimentoUseCase(getIt<IRecebimentoRepository>()),
  );
  getIt.registerLazySingleton(
    () => ExcluirRecebimentoUseCase(getIt<IRecebimentoRepository>()),
  );
  getIt.registerLazySingleton(
    () => ListarRecebimentosDoPlantaoUseCase(getIt<IRecebimentoRepository>()),
  );
  getIt.registerLazySingleton(
    () => ObterRecebimentosDoMesUseCase(getIt<IRecebimentoRepository>()),
  );
  getIt.registerLazySingleton(
    () => BuscarDivergenciasUseCase(getIt<IServicoRepository>()),
  );
  getIt.registerLazySingleton(() => const CalcularHorasTrabalhadasUseCase());
  getIt.registerLazySingleton(() => const ClassificarDiaUseCase());
  getIt.registerLazySingleton(() => const CalcularRetencoesUseCase());
  getIt.registerLazySingleton(() => const BuscarValorVigenteUseCase());
  getIt.registerLazySingleton(() => const ValidarObservacaoLgpdUseCase());
  getIt.registerLazySingleton(() => const CalcularConciliacaoMensalUseCase());

  // Dashboard
  getIt.registerLazySingleton(
    () => ObterResumoFinanceiroUseCase(
      obterDespesasMensaisUseCase: getIt<ObterDespesasMensaisUseCase>(),
      obterPlantoesMensaisUseCase: getIt<ObterPlantoesMensaisUseCase>(),
      obterRecebimentosDoMesUseCase: getIt<ObterRecebimentosDoMesUseCase>(),
      servicoRepository: getIt<IServicoRepository>(),
    ),
  );

  getIt.registerLazySingleton(() => NotificationService());

  // Financeiro Dashboard
  getIt.registerLazySingleton(
    () => FinanceiroDashboardDatasource(getIt<SupabaseClient>()),
  );
  getIt.registerLazySingleton<IFinanceiroDashboardRepository>(
    () => FinanceiroDashboardRepositoryImpl(
      getIt<FinanceiroDashboardDatasource>(),
    ),
  );
  getIt.registerLazySingleton(
    () => BuscarDashboardUseCase(
      getIt<IFinanceiroDashboardRepository>(),
      getIt<ObterPlantoesMensaisUseCase>(),
      getIt<ObterDespesasMensaisUseCase>(),
      getIt<ObterRecebimentosDoMesUseCase>(),
    ),
  );
  getIt.registerLazySingleton(
    () => SalvarMetaUseCase(getIt<IFinanceiroDashboardRepository>()),
  );
  getIt.registerLazySingleton(
    () => ExcluirMetaUseCase(getIt<IFinanceiroDashboardRepository>()),
  );

  // Relatórios
  getIt.registerLazySingleton(
    () => GerarRelatorioDespesasUseCase(getIt<ObterDespesasMensaisUseCase>()),
  );
  getIt.registerLazySingleton(
    () => GerarRelatorioPlantoesUseCase(
      getIt<ObterPlantoesMensaisUseCase>(),
      getIt<ObterRecebimentosDoMesUseCase>(),
    ),
  );
  getIt.registerLazySingleton(
    () => CompararMesesUseCase(
      gerarRelatorioDespesas: getIt<GerarRelatorioDespesasUseCase>(),
      gerarRelatorioPlantoes: getIt<GerarRelatorioPlantoesUseCase>(),
    ),
  );
  getIt.registerLazySingleton(
    () => MontarExportacaoUseCase(
      getIt<IServicoRepository>(),
      getIt<IRecebimentoRepository>(),
      getIt<IDespesaRepository>(),
    ),
  );
  getIt.registerLazySingleton(
    () => ExportarRelatorioUseCase(getIt<MontarExportacaoUseCase>(), const {
      FormatoArquivo.xlsx: XlsxCodificador(),
      FormatoArquivo.csv: CsvCodificador(),
    }, const CompartilhadorArquivo()),
  );

  // Importação de plantões
  getIt.registerLazySingleton<ILeitorPlanilha>(() => const LeitorPlanilha());
  getIt.registerLazySingleton<ISeletorPlanilha>(() => const SeletorPlanilha());
  getIt.registerLazySingleton(
    () => PrepararImportacaoUseCase(
      getIt<ILeitorPlanilha>(),
      getIt<TipoServicoRepository>(),
      getIt<IServicoRepository>(),
      getIt<ValidarObservacaoLgpdUseCase>(),
    ),
  );
  getIt.registerLazySingleton(
    () => ConfirmarImportacaoUseCase(
      getIt<TipoServicoRepository>(),
      getIt<IServicoRepository>(),
      getIt<IRecebimentoRepository>(),
    ),
  );
  getIt.registerLazySingleton(
    () => const CompartilharModeloUseCase(
      ModeloPlanilhaAsset(),
      CompartilhadorArquivo(),
    ),
  );
}
