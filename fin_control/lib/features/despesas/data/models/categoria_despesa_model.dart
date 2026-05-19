import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';

class CategoriaDespesaModel extends CategoriaDespesa {
  const CategoriaDespesaModel({
    required super.id,
    required super.usuarioId,
    required super.nome,
  });

  factory CategoriaDespesaModel.fromJson(Map<String, dynamic> json) {
    return CategoriaDespesaModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      nome: json['nome'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'nome': nome,
    };
  }
}
