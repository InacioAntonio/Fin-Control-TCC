import 'dart:convert';

import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/codificador_planilha.dart';

/// CSV no padrão do Excel/Sheets em português (spec, RN-08): UTF-8 com BOM,
/// separador `;`, decimal `,` sem milhar, datas DD/MM/AAAA. Cabeçalho na
/// linha 1; sem rodapé. Texto que começa com `= + - @` ganha `'` na frente.
class CsvCodificador implements ICodificadorPlanilha {
  const CsvCodificador();

  static const _bom = '﻿';
  static const _fimDeLinha = '\r\n';
  static final _pareceFormula = RegExp(r'^[=+\-@\t\r]');
  static final _precisaAspas = RegExp(r'[;"\r\n]');

  @override
  List<int> codificar(PlanilhaExportacao planilha) {
    if (planilha.tabelas.length != 1) {
      throw ArgumentError(
        'O CSV tem uma tabela por arquivo; recebeu ${planilha.tabelas.length}.',
      );
    }
    final tabela = planilha.tabelas.single;
    final linhas = [
      tabela.colunas.map(_texto).join(';'),
      for (final linha in tabela.linhas) _linha(linha),
      if (tabela.total != null) _linha(tabela.total!),
    ];
    return utf8.encode('$_bom${linhas.join(_fimDeLinha)}$_fimDeLinha');
  }

  String _linha(List<CelulaExportacao> celulas) =>
      celulas.map(_celula).join(';');

  String _celula(CelulaExportacao c) => switch (c) {
    CelulaTexto(:final valor) => _texto(valor),
    CelulaMoeda(:final valor) =>
      valor.toStringAsFixed(2).replaceFirst('.', ','),
    CelulaNumero(:final valor) => _numero(valor),
    CelulaData(:final valor) =>
      '${_dois(valor.day)}/${_dois(valor.month)}/${valor.year}',
    CelulaCompetencia(:final valor) => '${_dois(valor.month)}/${valor.year}',
    CelulaVazia() => '',
  };

  String _texto(String valor) {
    var v = _pareceFormula.hasMatch(valor) ? "'$valor" : valor;
    if (_precisaAspas.hasMatch(v)) v = '"${v.replaceAll('"', '""')}"';
    return v;
  }

  /// Inteiro sem casas (`12`); fracionário com até 2 casas (`12,5`).
  String _numero(num valor) {
    if (valor == valor.roundToDouble()) return valor.toInt().toString();
    final texto = valor
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
    return texto.replaceFirst('.', ',');
  }

  String _dois(int n) => n.toString().padLeft(2, '0');
}
