import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/financeiro_sync_bridge.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/domain/entities/totais_despesas.dart';
import 'package:fin_control/features/despesas/domain/usecases/atualizar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/create_categoria_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/criar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/deletar_despesa_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/delete_categoria_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/get_categorias_usecase.dart';
import 'package:fin_control/features/despesas/domain/usecases/obter_despesas_mensais_usecase.dart';

// =============================================================================
// 1. ESTADO E PROVIDER DE CATEGORIAS DE DESPESA
// =============================================================================

class CategoriasDespesaNotifier extends AsyncNotifier<List<CategoriaDespesa>> {
  @override
  Future<List<CategoriaDespesa>> build() async {
    return _carregar();
  }

  Future<List<CategoriaDespesa>> _carregar() async {
    final getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
    final getCategorias = getIt<GetCategoriasUseCase>();

    final usuario = await getUsuarioAtual();
    if (usuario == null) {
      throw Exception('Usuário não autenticado.');
    }

    return getCategorias(usuario.id);
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _carregar());
  }

  Future<void> criarCategoria(String nome) async {
    final getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
    final createCategoria = getIt<CreateCategoriaUseCase>();

    final usuario = await getUsuarioAtual();
    if (usuario == null) {
      throw Exception('Usuário não autenticado.');
    }

    final previousState = state;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await createCategoria(
        CategoriaDespesa(id: '', usuarioId: usuario.id, nome: nome),
      );
      notificarMutacaoCategoriasDespesaRef(ref);
      return _carregar();
    });

    if (state.hasError) {
      final error = state.error;
      state = previousState;
      throw error ?? Exception('Erro ao criar categoria.');
    }
  }

  Future<void> deletarCategoria(String id) async {
    final deleteCategoria = getIt<DeleteCategoriaUseCase>();

    final previousState = state;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await deleteCategoria(id);
      notificarMutacaoCategoriasDespesaRef(ref);
      return _carregar();
    });

    if (state.hasError) {
      final error = state.error;
      state = previousState;
      throw error ?? Exception('Erro ao deletar categoria.');
    }
  }
}

final categoriasDespesaProvider =
    AsyncNotifierProvider.autoDispose<
      CategoriasDespesaNotifier,
      List<CategoriaDespesa>
    >(CategoriasDespesaNotifier.new);

// =============================================================================
// 2. ESTADO E PROVIDER DE DESPESAS DO MÊS
// =============================================================================

class DespesasMesState {
  final DateTime mesReferencia;
  final List<Despesa> todasDespesas;
  final List<Despesa> despesasFiltradas;
  final String? categoriaSelecionadaId;
  final String busca;
  final double totalMes;
  final String? categoriaMaiorGasto;
  final double? valorMaiorGasto;

  const DespesasMesState({
    required this.mesReferencia,
    required this.todasDespesas,
    required this.despesasFiltradas,
    this.categoriaSelecionadaId,
    this.busca = '',
    required this.totalMes,
    this.categoriaMaiorGasto,
    this.valorMaiorGasto,
    this.totaisFiltrados = TotaisDespesas.zero,
  });

  /// Totais só das despesas que passam pelo filtro de categoria e pela busca.
  final TotaisDespesas totaisFiltrados;

  /// Há filtro de categoria ou busca aplicado.
  bool get filtroAtivo =>
      (categoriaSelecionadaId?.isNotEmpty ?? false) || busca.trim().isNotEmpty;

  bool get isEmpty => despesasFiltradas.isEmpty;

  factory DespesasMesState.fromDespesas({
    required DateTime mesReferencia,
    required List<Despesa> despesas,
    String? categoriaSelecionadaId,
    String busca = '',
  }) {
    final filtradas = despesas.where((d) {
      if (categoriaSelecionadaId != null &&
          categoriaSelecionadaId.isNotEmpty &&
          d.categoria.id != categoriaSelecionadaId) {
        return false;
      }
      if (busca.trim().isNotEmpty) {
        final termo = busca.trim().toLowerCase();
        final matchDescricao = d.descricao.toLowerCase().contains(termo);
        final matchCategoria = d.categoria.nome.toLowerCase().contains(termo);
        if (!matchDescricao && !matchCategoria) return false;
      }
      return true;
    }).toList();

    // Totais calculados no domínio (docs/RULES.md, R3).
    final totaisMes = TotaisDespesas.calcular(despesas);
    final totaisFiltrados = TotaisDespesas.calcular(filtradas);

    return DespesasMesState(
      mesReferencia: mesReferencia,
      todasDespesas: despesas,
      despesasFiltradas: filtradas,
      categoriaSelecionadaId: categoriaSelecionadaId,
      busca: busca,
      totalMes: totaisMes.total,
      categoriaMaiorGasto: totaisMes.categoriaMaiorGasto,
      valorMaiorGasto: totaisMes.valorMaiorGasto,
      totaisFiltrados: totaisFiltrados,
    );
  }

  DespesasMesState copyWith({
    DateTime? mesReferencia,
    List<Despesa>? todasDespesas,
    List<Despesa>? despesasFiltradas,
    String? categoriaSelecionadaId,
    bool clearCategoria = false,
    String? busca,
    double? totalMes,
    String? categoriaMaiorGasto,
    double? valorMaiorGasto,
  }) {
    return DespesasMesState(
      mesReferencia: mesReferencia ?? this.mesReferencia,
      todasDespesas: todasDespesas ?? this.todasDespesas,
      despesasFiltradas: despesasFiltradas ?? this.despesasFiltradas,
      categoriaSelecionadaId: clearCategoria
          ? null
          : (categoriaSelecionadaId ?? this.categoriaSelecionadaId),
      busca: busca ?? this.busca,
      totalMes: totalMes ?? this.totalMes,
      categoriaMaiorGasto: categoriaMaiorGasto ?? this.categoriaMaiorGasto,
      valorMaiorGasto: valorMaiorGasto ?? this.valorMaiorGasto,
      totaisFiltrados: despesasFiltradas != null
          ? TotaisDespesas.calcular(despesasFiltradas)
          : totaisFiltrados,
    );
  }
}

class DespesasMesNotifier extends AsyncNotifier<DespesasMesState> {
  DateTime _mesAtual = DateTime(DateTime.now().year, DateTime.now().month, 1);
  String? _categoriaSelecionadaId;
  String _busca = '';

  @override
  Future<DespesasMesState> build() async {
    return _carregar(
      mes: _mesAtual,
      categoriaId: _categoriaSelecionadaId,
      busca: _busca,
    );
  }

  Future<DespesasMesState> _carregar({
    required DateTime mes,
    String? categoriaId,
    String busca = '',
  }) async {
    final getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
    final obterDespesasMensais = getIt<ObterDespesasMensaisUseCase>();

    final usuario = await getUsuarioAtual();
    if (usuario == null) {
      throw Exception('Usuário não autenticado.');
    }

    final despesas = await obterDespesasMensais(usuario.id, mesReferencia: mes);

    _mesAtual = mes;
    _categoriaSelecionadaId = categoriaId;
    _busca = busca;

    return DespesasMesState.fromDespesas(
      mesReferencia: mes,
      despesas: despesas,
      categoriaSelecionadaId: categoriaId,
      busca: busca,
    );
  }

  Future<void> recarregar() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _carregar(
        mes: _mesAtual,
        categoriaId: _categoriaSelecionadaId,
        busca: _busca,
      ),
    );
  }

  Future<void> selecionarMes(DateTime novoMes) async {
    _mesAtual = DateTime(novoMes.year, novoMes.month, 1);
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => _carregar(
        mes: _mesAtual,
        categoriaId: _categoriaSelecionadaId,
        busca: _busca,
      ),
    );
  }

  void filtrarPorCategoria(String? categoriaId) {
    _categoriaSelecionadaId = categoriaId;
    final currentState = state.value;
    if (currentState != null) {
      state = AsyncValue.data(
        DespesasMesState.fromDespesas(
          mesReferencia: currentState.mesReferencia,
          despesas: currentState.todasDespesas,
          categoriaSelecionadaId: _categoriaSelecionadaId,
          busca: _busca,
        ),
      );
    }
  }

  void filtrarPorBusca(String busca) {
    _busca = busca;
    final currentState = state.value;
    if (currentState != null) {
      state = AsyncValue.data(
        DespesasMesState.fromDespesas(
          mesReferencia: currentState.mesReferencia,
          despesas: currentState.todasDespesas,
          categoriaSelecionadaId: _categoriaSelecionadaId,
          busca: _busca,
        ),
      );
    }
  }

  Future<void> criarDespesa(Despesa despesa) async {
    final criarDespesaUseCase = getIt<CriarDespesaUseCase>();
    final getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
    final usuario = await getUsuarioAtual();
    final resolvedUsuarioId = despesa.usuarioId.trim().isNotEmpty
        ? despesa.usuarioId
        : (usuario?.id ?? '');
    final despesaAjustada = despesa.copyWith(usuarioId: resolvedUsuarioId);

    // Se a despesa for de um mês diferente do atualmente exibido,
    // sincroniza o mês exibido para o mês da nova despesa
    if (_mesAtual.year != despesaAjustada.data.year ||
        _mesAtual.month != despesaAjustada.data.month) {
      _mesAtual = DateTime(
        despesaAjustada.data.year,
        despesaAjustada.data.month,
      );
    }

    final previousState = state;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await criarDespesaUseCase(despesaAjustada);
      notificarMutacaoDespesasRef(ref);
      return _carregar(
        mes: _mesAtual,
        categoriaId: _categoriaSelecionadaId,
        busca: _busca,
      );
    });

    if (state.hasError) {
      final error = state.error;
      state = previousState;
      throw error ?? Exception('Erro ao criar despesa.');
    }
  }

  Future<void> atualizarDespesa(Despesa despesa) async {
    final atualizarDespesaUseCase = getIt<AtualizarDespesaUseCase>();
    final getUsuarioAtual = getIt<GetUsuarioAtualUseCase>();
    final usuario = await getUsuarioAtual();
    final resolvedUsuarioId = despesa.usuarioId.trim().isNotEmpty
        ? despesa.usuarioId
        : (usuario?.id ?? '');
    final despesaAjustada = despesa.copyWith(usuarioId: resolvedUsuarioId);

    final previousState = state;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await atualizarDespesaUseCase(despesaAjustada);
      notificarMutacaoDespesasRef(ref);
      return _carregar(
        mes: _mesAtual,
        categoriaId: _categoriaSelecionadaId,
        busca: _busca,
      );
    });

    if (state.hasError) {
      final error = state.error;
      state = previousState;
      throw error ?? Exception('Erro ao atualizar despesa.');
    }
  }

  Future<void> deletarDespesa(String id) async {
    final deletarDespesaUseCase = getIt<DeletarDespesaUseCase>();

    final previousState = state;
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      await deletarDespesaUseCase(id);
      notificarMutacaoDespesasRef(ref);
      return _carregar(
        mes: _mesAtual,
        categoriaId: _categoriaSelecionadaId,
        busca: _busca,
      );
    });

    if (state.hasError) {
      final error = state.error;
      state = previousState;
      throw error ?? Exception('Erro ao deletar despesa.');
    }
  }
}

final despesasMesProvider =
    AsyncNotifierProvider.autoDispose<DespesasMesNotifier, DespesasMesState>(
      DespesasMesNotifier.new,
    );
