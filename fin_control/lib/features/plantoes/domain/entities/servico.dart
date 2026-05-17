import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';

enum StatusServico { pendente, pago, cancelado, divergente }

class Servico {
  final String id;
  final String usuarioId;
  final TipoServico tipo;
  final DateTime data;
  final double valorHora;
  final double quantidade;
  final double valorRecebidoReal;
  final StatusServico status;

  const Servico({
    required this.id,
    required this.usuarioId,
    required this.tipo,
    required this.data,
    required this.valorHora,
    required this.quantidade,
    required this.valorRecebidoReal,
    required this.status,
  });

  double get valorEsperado => valorHora * quantidade;
  
  double get divergencia => valorRecebidoReal - valorEsperado;
  
  bool get possuiDivergencia => divergencia != 0;
}
