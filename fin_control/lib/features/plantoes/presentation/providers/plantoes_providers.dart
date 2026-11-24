import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/reactive/financeiro_sync_bridge.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/resultado_registro_plantao.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/totais_plantoes.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_divergencias_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_pendentes_por_tipo_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_servicos_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/buscar_ultimos_plantoes_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/delete_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:fin_control/features/plantoes/domain/usecases/create_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/update_tipo_servico_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';

// =============================================================================
// 1. TIPOS DE SERVIÇO PROVIDER
// =============================================================================

class TiposServicoNotifier extends AsyncNotifier<List<TipoServico>> {
  @override
  Future<List<TipoServico>> build() async {
    return _carregar();
  }

  Future<List<TipoServico>> _carregar() async {
    final getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
    final getTiposServico = getIt<GetTiposServicoUseCase>();

    final usuario = await getUsuarioAtual();
    if (usuario == null) {
      throw Exception('Usuário não autenticado.');
    }

    return getTiposServico(usuario.id);
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregar());
  }

  Future<void> deletar(String id) async {
    final deleteTipoServico = getIt<DeleteTipoServicoUseCase>();
    await deleteTipoServico(id);
    await recarregar();
  }
}

final tiposServicoProvider =
    AsyncNotifierProvider.autoDispose<TiposServicoNotifier, List<TipoServico>>(
      TiposServicoNotifier.new,
    );

// =============================================================================
// 2. DIVERGÊNCIAS PROVIDER
// =============================================================================

class DivergenciasState {
  final List<Servico> todas;
  final List<Servico> filtradas;
  final String busca;
  final double totalDivergente;

  const DivergenciasState({
    required this.todas,
    required this.filtradas,
    required this.busca,
    required this.totalDivergente,
  });

  bool get isEmpty => filtradas.isEmpty;

  DivergenciasState copyWith({
    List<Servico>? todas,
    List<Servico>? filtradas,
    String? busca,
    double? totalDivergente,
  }) {
    return DivergenciasState(
      todas: todas ?? this.todas,
      filtradas: filtradas ?? this.filtradas,
      busca: busca ?? this.busca,
      totalDivergente: totalDivergente ?? this.totalDivergente,
    );
  }
}

class DivergenciasNotifier extends AsyncNotifier<DivergenciasState> {
  String _busca = '';

  @override
  Future<DivergenciasState> build() async {
    _busca = '';
    return _carregar();
  }

  Future<DivergenciasState> _carregar() async {
    final getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
    final buscarDivergencias = getIt<BuscarDivergenciasUseCase>();

    final usuario = await getUsuarioAtual();
    if (usuario == null) {
      throw Exception('Usuário não autenticado.');
    }

    final todas = await buscarDivergencias(usuario.id);
    return _aplicarFiltro(todas, _busca);
  }

  void filtrar(String query) {
    _busca = query;
    final current = state.value;
    if (current != null) {
      state = AsyncData(_aplicarFiltro(current.todas, _busca));
    }
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregar());
  }

  static DivergenciasState _aplicarFiltro(List<Servico> todas, String query) {
    final q = query.trim().toLowerCase();
    final filtradas = q.isEmpty
        ? todas
        : todas.where((s) {
            final matchNome = s.tipo.nome.toLowerCase().contains(q);
            final matchLocal = s.tipo.local?.toLowerCase().contains(q) ?? false;
            final matchNf = s.notaFiscal?.toLowerCase().contains(q) ?? false;
            return matchNome || matchLocal || matchNf;
          }).toList();

    final total = filtradas.fold<double>(
      0,
      (sum, s) => sum + s.diferenca.abs(),
    );

    return DivergenciasState(
      todas: todas,
      filtradas: filtradas,
      busca: query,
      totalDivergente: total,
    );
  }
}

final divergenciasProvider =
    AsyncNotifierProvider.autoDispose<DivergenciasNotifier, DivergenciasState>(
      DivergenciasNotifier.new,
    );

// =============================================================================
// 3. PLANTÕES PENDENTES / HISTÓRICO PROVIDER
// =============================================================================

class PlantoesPendentesState {
  final List<Servico> todos;
  final List<Servico> filtrados;
  final StatusServico? filtroStatus;
  final String busca;

  /// Totais de [filtrados], calculados no domínio (docs/RULES.md, R3).
  final TotaisPlantoes totais;

  const PlantoesPendentesState({
    required this.todos,
    required this.filtrados,
    this.totais = TotaisPlantoes.zero,
    this.filtroStatus,
    this.busca = '',
  });

  PlantoesPendentesState copyWith({
    List<Servico>? todos,
    List<Servico>? filtrados,
    StatusServico? filtroStatus,
    bool clearFiltroStatus = false,
    String? busca,
  }) {
    return PlantoesPendentesState(
      todos: todos ?? this.todos,
      filtrados: filtrados ?? this.filtrados,
      totais: filtrados != null ? TotaisPlantoes.calcular(filtrados) : totais,
      filtroStatus: clearFiltroStatus
          ? null
          : (filtroStatus ?? this.filtroStatus),
      busca: busca ?? this.busca,
    );
  }
}

class PlantoesPendentesNotifier extends AsyncNotifier<PlantoesPendentesState> {
  PlantoesPendentesNotifier(this.tipoServicoId);

  final String? tipoServicoId;
  StatusServico? _filtroStatus;
  String _busca = '';

  @override
  Future<PlantoesPendentesState> build() async {
    _filtroStatus = null;
    _busca = '';
    return _carregar(tipoServicoId);
  }

  Future<PlantoesPendentesState> _carregar(String? tipoServicoId) async {
    final getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
    final usuario = await getUsuarioAtual();
    if (usuario == null) {
      throw Exception('Usuário não autenticado.');
    }

    final List<Servico> data;
    if (tipoServicoId != null) {
      final buscarPorTipo = getIt<BuscarPendentesPorTipoUseCase>();
      data = await buscarPorTipo(usuario.id, tipoServicoId);
    } else {
      final buscarServicos = getIt<BuscarServicosUseCase>();
      data = await buscarServicos(usuario.id);
    }

    return _aplicarFiltros(data, _filtroStatus, _busca);
  }

  void setFiltroStatus(StatusServico? status) {
    _filtroStatus = status;
    final current = state.value;
    if (current != null) {
      state = AsyncData(_aplicarFiltros(current.todos, _filtroStatus, _busca));
    }
  }

  void setBusca(String busca) {
    _busca = busca;
    final current = state.value;
    if (current != null) {
      state = AsyncData(_aplicarFiltros(current.todos, _filtroStatus, _busca));
    }
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregar(tipoServicoId));
  }

  static PlantoesPendentesState _aplicarFiltros(
    List<Servico> todos,
    StatusServico? filtroStatus,
    String busca,
  ) {
    var filtrados = todos;

    if (filtroStatus != null) {
      filtrados = filtrados.where((s) => s.status == filtroStatus).toList();
    }

    final q = busca.trim().toLowerCase();
    if (q.isNotEmpty) {
      filtrados = filtrados.where((s) {
        final matchNome = s.tipo.nome.toLowerCase().contains(q);
        final matchLocal = s.tipo.local?.toLowerCase().contains(q) ?? false;
        return matchNome || matchLocal;
      }).toList();
    }

    return PlantoesPendentesState(
      todos: todos,
      filtrados: filtrados,
      filtroStatus: filtroStatus,
      busca: busca,
      totais: TotaisPlantoes.calcular(filtrados),
    );
  }
}

final plantoesPendentesProvider = AsyncNotifierProvider.autoDispose
    .family<PlantoesPendentesNotifier, PlantoesPendentesState, String?>(
      (tipoServicoId) => PlantoesPendentesNotifier(tipoServicoId),
    );

// =============================================================================
// 4. ÚLTIMOS PLANTÕES (HOME) PROVIDER
// =============================================================================

class UltimosPlantoesNotifier extends AsyncNotifier<List<Servico>> {
  @override
  Future<List<Servico>> build() => _carregar();

  Future<List<Servico>> _carregar() async {
    final usuario = await getIt<GetUsuarioAtualUseCase>()();
    if (usuario == null) {
      throw Exception('Usuário não autenticado.');
    }
    return getIt<BuscarUltimosPlantoesUseCase>()(usuario.id, limite: 5);
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregar());
  }
}

final ultimosPlantoesProvider =
    AsyncNotifierProvider.autoDispose<UltimosPlantoesNotifier, List<Servico>>(
      UltimosPlantoesNotifier.new,
    );

// =============================================================================
// 5. AÇÕES (MUTAÇÕES) — loading/erro vivem no AsyncValue, nunca no widget
// =============================================================================

/// Registrar plantão. Gravar invalida os providers financeiros dependentes;
/// achar plantão parecido (nada gravado) não invalida nada.
class RegistrarPlantaoNotifier
    extends AsyncNotifier<ResultadoRegistroPlantao?> {
  @override
  FutureOr<ResultadoRegistroPlantao?> build() => null;

  Future<void> registrar({
    required TipoServico tipoServico,
    required DateTime data,
    required double quantidade,
    required double valorHora,
    TipoPlantao? tipoPlantao,
    OrigemPlantao? origemPlantao,
    int percentualDesconto = 0,
    String? observacoes,
    bool confirmarSemelhante = false,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => getIt<RegistrarPlantaoUseCase>()(
        tipoServico: tipoServico,
        data: data,
        quantidade: quantidade,
        valorHora: valorHora,
        tipoPlantao: tipoPlantao,
        origemPlantao: origemPlantao,
        percentualDesconto: percentualDesconto,
        observacoes: observacoes,
        confirmarSemelhante: confirmarSemelhante,
      ),
    );
    if (state.value is PlantaoRegistrado) notificarMutacaoFinanceiraRef(ref);
  }
}

final registrarPlantaoProvider =
    AsyncNotifierProvider.autoDispose<
      RegistrarPlantaoNotifier,
      ResultadoRegistroPlantao?
    >(RegistrarPlantaoNotifier.new);

/// Lançamentos (pagamentos) de um plantão, do mais recente para o mais antigo.
class RecebimentosDoPlantaoNotifier extends AsyncNotifier<List<Recebimento>> {
  RecebimentosDoPlantaoNotifier(this.servicoId);

  final String servicoId;

  @override
  Future<List<Recebimento>> build() => _carregar();

  Future<List<Recebimento>> _carregar() =>
      getIt<ListarRecebimentosDoPlantaoUseCase>()(servicoId);

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_carregar);
  }
}

final recebimentosDoPlantaoProvider = AsyncNotifierProvider.autoDispose
    .family<RecebimentosDoPlantaoNotifier, List<Recebimento>, String>(
      (servicoId) => RecebimentosDoPlantaoNotifier(servicoId),
    );

/// Registrar, editar e excluir lançamentos. O status e o total do plantão são
/// recalculados pelo gatilho do banco; aqui só se invalida o que depende deles.
class RecebimentoAcoesNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> registrar({
    required Servico servico,
    required double valorRecebido,
    double valorGlosa = 0,
    SituacaoGlosa? situacaoGlosa,
    String? motivoGlosa,
    DateTime? dataPagamento,
    DateTime? competencia,
    String? notaFiscal,
    String? observacoes,
  }) => _executar(
    servico.id,
    () async => getIt<RegistrarRecebimentoUseCase>()(
      servico: servico,
      valorRecebido: valorRecebido,
      valorGlosa: valorGlosa,
      situacaoGlosa: situacaoGlosa,
      motivoGlosa: motivoGlosa,
      dataPagamento: dataPagamento,
      competencia: competencia,
      notaFiscal: notaFiscal,
      observacoes: observacoes,
    ),
  );

  Future<void> editar(Recebimento recebimento) => _executar(
    recebimento.servicoId,
    () async => getIt<EditarRecebimentoUseCase>()(recebimento),
  );

  Future<void> excluir(Recebimento recebimento) => _executar(
    recebimento.servicoId,
    () async => getIt<ExcluirRecebimentoUseCase>()(recebimento.id),
  );

  Future<void> _executar(String servicoId, Future<void> Function() acao) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(acao);
    if (!state.hasError) {
      ref.invalidate(recebimentosDoPlantaoProvider(servicoId));
      notificarMutacaoFinanceiraRef(ref);
    }
  }
}

final recebimentoAcoesProvider =
    AsyncNotifierProvider.autoDispose<RecebimentoAcoesNotifier, void>(
      RecebimentoAcoesNotifier.new,
    );

/// Criar/editar tipo de serviço (hospital/vínculo).
class TipoServicoSaveNotifier extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> salvar({
    TipoServico? existente,
    required String nome,
    String? local,
    required double valorServico,
    required double valorDesconto,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      if (existente != null) {
        await getIt<UpdateTipoServicoUseCase>()(
          TipoServico(
            id: existente.id,
            usuarioId: existente.usuarioId,
            nome: nome,
            local: local,
            valorServico: valorServico,
            valorDesconto: valorDesconto,
          ),
        );
        return;
      }
      final usuario = await getIt<GetUsuarioAtualUseCase>()();
      if (usuario == null) throw StateError('Usuário não autenticado');
      await getIt<CreateTipoServicoUseCase>()(
        TipoServico(
          id: '',
          usuarioId: usuario.id,
          nome: nome,
          local: local,
          valorServico: valorServico,
          valorDesconto: valorDesconto,
        ),
      );
    });
  }
}

final tipoServicoSaveProvider =
    AsyncNotifierProvider.autoDispose<TipoServicoSaveNotifier, void>(
      TipoServicoSaveNotifier.new,
    );
