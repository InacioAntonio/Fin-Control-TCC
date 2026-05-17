import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

class TipoServicoModel extends TipoServico {
  const TipoServicoModel({
    required super.id,
    required super.nome,
    required super.descricao,
  });

  factory TipoServicoModel.fromJson(Map<String, dynamic> json) {
    return TipoServicoModel(
      id: json['id'] as String,
      nome: json['nome'] as String,
      descricao: json['descricao'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nome': nome,
      'descricao': descricao,
    };
  }
}
