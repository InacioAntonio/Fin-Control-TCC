import 'package:fin_control/features/despesas/domain/entities/despesa.dart';
import 'package:fin_control/features/despesas/data/models/categoria_despesa_model.dart';

class DespesaModel extends Despesa {
  const DespesaModel({
    required super.id,
    required super.usuarioId,
    required super.categoria,
    required super.descricao,
    required super.valor,
    required super.data,
  });

  factory DespesaModel.fromJson(Map<String, dynamic> json) {
    return DespesaModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      categoria: CategoriaDespesaModel.fromJson(
        json['categoria'] as Map<String, dynamic>,
      ),
      descricao: json['descricao'] as String,
      valor: (json['valor'] as num).toDouble(),
      data: DateTime.parse(json['data'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'categoria_id': categoria.id,
      'descricao': descricao,
      'valor': valor,
      'data': data.toIso8601String(),
    };
  }
}
