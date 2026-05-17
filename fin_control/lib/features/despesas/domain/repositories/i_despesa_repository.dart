import 'package:fin_control/features/despesas/domain/entities/despesa.dart';

abstract class IDespesaRepository {
  Future<List<Despesa>> buscarPorUsuario(String usuarioId);
  Future<void> registrar(Despesa despesa);
}
