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

  Despesa copyWith({
    String? id,
    String? usuarioId,
    CategoriaDespesa? categoria,
    String? descricao,
    double? valor,
    DateTime? data,
  }) {
    return Despesa(
      id: id ?? this.id,
      usuarioId: usuarioId ?? this.usuarioId,
      categoria: categoria ?? this.categoria,
      descricao: descricao ?? this.descricao,
      valor: valor ?? this.valor,
      data: data ?? this.data,
    );
  }
}
