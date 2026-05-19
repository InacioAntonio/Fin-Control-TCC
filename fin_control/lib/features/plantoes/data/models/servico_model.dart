import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/data/models/tipo_servico_model.dart';

class ServicoModel extends Servico {
  const ServicoModel({
    required super.id,
    required super.usuarioId,
    required super.tipo,
    required super.data,
    required super.valorHora,
    required super.quantidade,
    required super.valorRecebidoReal,
    required super.status,
  });

  factory ServicoModel.fromJson(Map<String, dynamic> json) {
    return ServicoModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      tipo: TipoServicoModel.fromJson(json['tipo']).toEntity(),
      data: DateTime.parse(json['data'] as String),
      valorHora: (json['valor_hora'] as num).toDouble(),
      quantidade: (json['quantidade'] as num).toDouble(),
      valorRecebidoReal: (json['valor_recebido_real'] as num).toDouble(),
      status: StatusServico.values.firstWhere(
        (e) => e.name == json['status'],
        orElse: () => StatusServico.pendente,
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'tipo_id': tipo.id,
      'data': data.toIso8601String(),
      'valor_hora': valorHora,
      'quantidade': quantidade,
      'valor_recebido_real': valorRecebidoReal,
      'status': status.name,
    };
  }
}
