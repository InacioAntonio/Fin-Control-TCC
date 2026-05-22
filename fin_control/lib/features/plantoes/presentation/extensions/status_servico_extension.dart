import 'package:flutter/material.dart';
import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';

extension StatusServicoVisual on StatusServico {
  Color get bgColor => switch (this) {
    StatusServico.pago => AppColors.pagoBg,
    StatusServico.pagoParcial => AppColors.pagoParcialBg,
    StatusServico.atrasado => AppColors.atrasadoBg,
    StatusServico.divergente => AppColors.divergenteBg,
    StatusServico.cancelado => AppColors.surfaceContainerHigh,
    StatusServico.pendente => AppColors.pendenteBg,
  };

  Color get textColor => switch (this) {
    StatusServico.pago => AppColors.pagoText,
    StatusServico.pagoParcial => AppColors.pagoParcialText,
    StatusServico.atrasado => AppColors.atrasadoText,
    StatusServico.divergente => AppColors.divergenteText,
    StatusServico.cancelado => AppColors.onSurfaceVariant,
    StatusServico.pendente => AppColors.pendenteText,
  };

  String get label => switch (this) {
    StatusServico.pago => 'PAGO',
    StatusServico.pagoParcial => 'PARCIAL',
    StatusServico.atrasado => 'ATRASADO',
    StatusServico.divergente => 'DIVERGENTE',
    StatusServico.cancelado => 'CANCELADO',
    StatusServico.pendente => 'PENDENTE',
  };
}
