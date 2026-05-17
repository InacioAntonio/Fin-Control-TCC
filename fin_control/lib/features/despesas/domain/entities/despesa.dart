import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';

class Despesa {
  final String id;
  final String usuarioId;
  final CategoriaDespesa categoria;
  final String descricao;
  final double valor;
  final DateTime data;

  const Despesa({
    required this.id,
    required this.usuarioId,
    required this.categoria,
    required this.descricao,
    required this.valor,
    required this.data,
  });
}
