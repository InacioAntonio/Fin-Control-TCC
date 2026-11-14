import 'package:flutter/widgets.dart';

/// Espaçamentos padrão do app.
abstract final class AppSpacing {
  /// Margem lateral e superior das telas.
  static const double tela = 24;

  /// Respiro no fim de listas com botão flutuante (+): o último item rola
  /// acima do botão em vez de ficar coberto por ele.
  static const double respiroFab = 96;

  /// Padding de lista/rolagem em tela que tem botão flutuante.
  static const EdgeInsets listaComFab = EdgeInsets.fromLTRB(
    tela,
    tela,
    tela,
    respiroFab,
  );
}
