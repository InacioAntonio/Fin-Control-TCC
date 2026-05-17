import 'package:fin_control/features/despesas/domain/entities/categoria_despesa.dart';

class CategoriaDespesaModel extends CategoriaDespesa {
  const CategoriaDespesaModel({
    required super.id,
    required super.nome,
    super.corHex,
  });

  factory CategoriaDespesaModel.fromJson(Map<String, dynamic> json) {
    return CategoriaDespesaModel(
      id: json['id'] as String,
      nome: json['nome'] as String,
      corHex: json['cor_hex'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'cor_hex': corHex,
    };
  }
}
