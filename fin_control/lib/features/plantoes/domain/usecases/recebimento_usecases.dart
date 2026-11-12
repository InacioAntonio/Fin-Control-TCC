import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';

/// Lança um pagamento num plantão. Valida a RN-02 e bloqueia plantão cancelado
/// (RN-09). O status e o total do plantão são recalculados pelo gatilho do banco.
class RegistrarRecebimentoUseCase {
  final IRecebimentoRepository _repository;

  const RegistrarRecebimentoUseCase(this._repository);

  Future<void> call({
    required Servico servico,
    required double valorRecebido,
    double valorGlosa = 0,
    SituacaoGlosa? situacaoGlosa,
    String? motivoGlosa,
    DateTime? dataPagamento,
    DateTime? competencia,
    String? notaFiscal,
    String? observacoes,
  }) {
    if (servico.status == StatusServico.cancelado) {
      throw Exception('Plantão cancelado não aceita pagamentos.');
    }
    _validar(valorRecebido, valorGlosa, situacaoGlosa, motivoGlosa);

    return _repository.criar(
      Recebimento(
        id: '',
        servicoId: servico.id,
        valorRecebido: valorRecebido,
        valorGlosa: valorGlosa,
        situacaoGlosa: valorGlosa > 0 ? situacaoGlosa : null,
        motivoGlosa: situacaoGlosa == SituacaoGlosa.contestada
            ? motivoGlosa
            : null,
        dataPagamento: dataPagamento ?? DateTime.now(),
        competencia: competencia ?? servico.mesReferencia,
        notaFiscal: notaFiscal,
        observacoes: observacoes,
      ),
    );
  }
}

class EditarRecebimentoUseCase {
  final IRecebimentoRepository _repository;

  const EditarRecebimentoUseCase(this._repository);

  Future<void> call(Recebimento recebimento) {
    _validar(
      recebimento.valorRecebido,
      recebimento.valorGlosa,
      recebimento.situacaoGlosa,
      recebimento.motivoGlosa,
    );
    return _repository.atualizar(recebimento);
  }
}

class ExcluirRecebimentoUseCase {
  final IRecebimentoRepository _repository;

  const ExcluirRecebimentoUseCase(this._repository);

  Future<void> call(String recebimentoId) => _repository.excluir(recebimentoId);
}

class ListarRecebimentosDoPlantaoUseCase {
  final IRecebimentoRepository _repository;

  const ListarRecebimentosDoPlantaoUseCase(this._repository);

  Future<List<Recebimento>> call(String servicoId) =>
      _repository.listarPorServico(servicoId);
}

/// Lançamentos cuja competência é o mês: base do "recebido do mês" (RN-06).
class ObterRecebimentosDoMesUseCase {
  final IRecebimentoRepository _repository;

  const ObterRecebimentosDoMesUseCase(this._repository);

  Future<List<Recebimento>> call(String usuarioId, {DateTime? mesReferencia}) =>
      _repository.listarPorCompetencia(
        usuarioId,
        mesReferencia ?? DateTime.now(),
      );
}

void _validar(
  double valorRecebido,
  double valorGlosa,
  SituacaoGlosa? situacao,
  String? motivo,
) {
  final erros = validarRecebimento(
    valorRecebido: valorRecebido,
    valorGlosa: valorGlosa,
    situacaoGlosa: situacao,
    motivoGlosa: motivo,
  );
  if (erros.isNotEmpty) {
    throw Exception(erros.values.first);
  }
}
