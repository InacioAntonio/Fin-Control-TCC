import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';

/// Repositório de teste: gera 1 lançamento por plantão já recebido (PAGO ou
/// PAGO_PARCIAL), na competência do plantão. Espelha o que o gatilho e a
/// migração produzem no banco (RN-08).
class RecebimentosDePlantoesFake implements IRecebimentoRepository {
  final List<Servico> plantoes;

  const RecebimentosDePlantoesFake(this.plantoes);

  List<Recebimento> get _todos => [
    for (final p in plantoes)
      if (p.foiRecebido)
        Recebimento(
          id: 'rec-${p.id}',
          servicoId: p.id,
          valorRecebido: p.valorRecebidoReal,
          competencia: p.mesReferencia,
          tipoServicoNome: p.tipo.nome,
        ),
  ];

  @override
  Future<List<Recebimento>> listarPorCompetencia(
    String usuarioId,
    DateTime mes,
  ) async => _todos
      .where(
        (r) =>
            r.competencia.year == mes.year && r.competencia.month == mes.month,
      )
      .toList();

  @override
  Future<List<Recebimento>> listarPorServico(String servicoId) async =>
      _todos.where((r) => r.servicoId == servicoId).toList();

  @override
  Future<void> criar(Recebimento recebimento) =>
      throw UnimplementedError('somente leitura');

  @override
  Future<void> criarEmLote(List<Recebimento> recebimentos) =>
      throw UnimplementedError('somente leitura');

  @override
  Future<void> atualizar(Recebimento recebimento) =>
      throw UnimplementedError('somente leitura');

  @override
  Future<void> excluir(String recebimentoId) =>
      throw UnimplementedError('somente leitura');
}

ObterRecebimentosDoMesUseCase obterRecebimentosDe(List<Servico> plantoes) =>
    ObterRecebimentosDoMesUseCase(RecebimentosDePlantoesFake(plantoes));
