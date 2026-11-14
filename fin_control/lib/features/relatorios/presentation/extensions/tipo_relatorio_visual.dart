import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:flutter/material.dart';

/// Texto e ícone de cada relatório no catálogo (Stitch "Exportar Relatórios").
extension TipoRelatorioVisual on TipoRelatorio {
  String get descricao => switch (this) {
    TipoRelatorio.plantoes =>
      'Cada plantão com valor esperado, recebido, glosa e status',
    TipoRelatorio.pagamentos =>
      'Cada pagamento recebido, com glosa reconhecida ou contestada',
    TipoRelatorio.porServico =>
      'Quanto cada local rendeu: plantões, previsto, recebido e em aberto',
    TipoRelatorio.despesas => 'Cada despesa por data e categoria',
    TipoRelatorio.balanco => 'Mês a mês: previsto, recebido, despesas e saldo',
    TipoRelatorio.completo => 'Todas as tabelas em abas de um único arquivo',
  };

  IconData get icone => switch (this) {
    TipoRelatorio.plantoes => Icons.event_available_outlined,
    TipoRelatorio.pagamentos => Icons.receipt_long_outlined,
    TipoRelatorio.porServico => Icons.local_hospital_outlined,
    TipoRelatorio.despesas => Icons.account_balance_wallet_outlined,
    TipoRelatorio.balanco => Icons.bar_chart_rounded,
    TipoRelatorio.completo => Icons.folder_copy_outlined,
  };

  Color get corIcone => switch (this) {
    TipoRelatorio.pagamentos => AppColors.secondary,
    TipoRelatorio.despesas => AppColors.tertiary,
    TipoRelatorio.balanco => AppColors.onSurfaceVariant,
    TipoRelatorio.completo => AppColors.onPrimary,
    _ => AppColors.primary,
  };

  /// Relatórios entregues até agora (fatias 1 e 2). Os outros
  /// aparecem no catálogo como "Em breve".
  bool get disponivel =>
      this != TipoRelatorio.porServico && this != TipoRelatorio.completo;

  List<String> get formatos =>
      aceitaCsv ? const ['XLSX', 'CSV'] : const ['Só XLSX'];
}
