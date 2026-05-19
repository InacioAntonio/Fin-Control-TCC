import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

class TipoServicoModel {
  final String id;
  final String usuarioId;
  final String nome;
  final String? local;
  final double valorServico;
  final double valorDesconto;

  const TipoServicoModel({
    required this.id,
    required this.usuarioId,
    required this.nome,
    this.local,
    required this.valorServico,
    this.valorDesconto = 0.0,
  });

  factory TipoServicoModel.fromJson(Map<String, dynamic> json) {
    return TipoServicoModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      nome: json['nome'] as String,
      local: json['local'] as String?,
      valorServico: double.tryParse(json['valor_servico'].toString()) ?? 0.0,
      valorDesconto:
          double.tryParse(json['valor_desconto']?.toString() ?? '0.0') ?? 0.0,
    );
  }

  factory TipoServicoModel.fromEntity(TipoServico entity) {
    return TipoServicoModel(
      id: entity.id,
      usuarioId: entity.usuarioId,
      nome: entity.nome,
      local: entity.local,
      valorServico: entity.valorServico,
      valorDesconto: entity.valorDesconto,
    );
  }

  TipoServico toEntity() {
    return TipoServico(
      id: id,
      usuarioId: usuarioId,
      nome: nome,
      local: local,
      valorServico: valorServico,
      valorDesconto: valorDesconto,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'nome': nome,
      'local': local,
      'valor_servico': valorServico,
      'valor_desconto': valorDesconto,
    };
  }
}
