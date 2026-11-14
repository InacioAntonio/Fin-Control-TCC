import 'package:fin_control/core/theme/colors.dart';
import 'package:fin_control/core/theme/shadows.dart';
import 'package:fin_control/core/theme/typography.dart';
import 'package:flutter/material.dart';

/// Card de um relatório no catálogo de exportação. Puro: recebe tudo pronto.
/// `destaque` = card azul (Completo). Sem `onTap` = indisponível ("Em breve").
class RelatorioExportCard extends StatelessWidget {
  final String titulo;
  final String descricao;
  final IconData icone;
  final Color corIcone;
  final List<String> formatos;
  final bool destaque;
  final VoidCallback? onTap;

  const RelatorioExportCard({
    super.key,
    required this.titulo,
    required this.descricao,
    required this.icone,
    required this.corIcone,
    required this.formatos,
    this.destaque = false,
    this.onTap,
  });

  bool get _disponivel => onTap != null;

  @override
  Widget build(BuildContext context) {
    final corTexto = destaque ? AppColors.onPrimary : AppColors.onSurface;
    final corSecundaria = destaque
        ? AppColors.onPrimary.withValues(alpha: 0.9)
        : AppColors.onSurfaceVariant;

    return Opacity(
      opacity: _disponivel ? 1 : 0.55,
      child: Container(
        decoration: BoxDecoration(
          color: destaque ? null : AppColors.surfaceContainerLowest,
          gradient: destaque
              ? const LinearGradient(
                  colors: [AppColors.gradStart, AppColors.gradEnd],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          borderRadius: BorderRadius.circular(20),
          boxShadow: destaque ? AppShadows.ambient : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: destaque
                          ? AppColors.onPrimary.withValues(alpha: 0.2)
                          : corIcone.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icone, color: corIcone),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          titulo,
                          style: AppTypography.title.copyWith(color: corTexto),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          descricao,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySm.copyWith(
                            color: corSecundaria,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            if (_disponivel)
                              for (final f in formatos) _chip(f)
                            else
                              _chip('Em breve'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (_disponivel) ...[
                    const SizedBox(width: 8),
                    Icon(Icons.chevron_right, color: corSecundaria),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chip(String texto) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: destaque
          ? AppColors.onPrimary.withValues(alpha: 0.2)
          : AppColors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      texto,
      style: AppTypography.labelSm.copyWith(
        color: destaque ? AppColors.onPrimary : AppColors.onSurfaceVariant,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
