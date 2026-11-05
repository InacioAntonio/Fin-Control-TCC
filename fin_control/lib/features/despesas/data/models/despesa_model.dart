import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';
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
    final categoriaRaw = json['categoria'];
    final CategoriaDespesa categoria;
    if (categoriaRaw is Map<String, dynamic>) {
      categoria = CategoriaDespesaModel.fromJson(categoriaRaw);
    } else {
      categoria = CategoriaDespesa(
        id: json['categoria_id'] as String? ?? '',
        usuarioId: json['usuario_id'] as String?,
        nome: 'Outros',
      );
    }

    return DespesaModel(
      id: json['id'] as String? ?? '',
      usuarioId: json['usuario_id'] as String? ?? '',
      categoria: categoria,
      descricao: json['descricao'] as String? ?? '',
      valor: (json['valor'] as num?)?.toDouble() ?? 0.0,
      data: json['data'] != null
          ? DateTime.parse(json['data'] as String)
          : DateTime.now(),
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
