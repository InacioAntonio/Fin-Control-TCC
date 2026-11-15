import 'dart:convert';

import 'package:excel/excel.dart';
import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/services/leitor_planilha.dart';

/// `.xlsx` pelo pacote `excel`; `.csv` sem pacote (spec, seção 7).
class LeitorPlanilha implements ILeitorPlanilha {
  const LeitorPlanilha();

  /// Bem acima de 1.000 linhas; protege de um arquivo errado enorme.
  static const _tamanhoMaximo = 5 * 1024 * 1024;

  static const _naoLido = PlanilhaInvalida(
    'Não foi possível ler o arquivo. Salve a planilha como .xlsx ou .csv '
    'e tente de novo.',
  );

  @override
  List<List<Object?>> ler(ArquivoPlanilha arquivo) {
    if (arquivo.bytes.isEmpty) {
      throw const PlanilhaInvalida('O arquivo está vazio.');
    }
    if (arquivo.bytes.length > _tamanhoMaximo) {
      throw const PlanilhaInvalida(
        'O arquivo passa de 5 MB. Deixe só a aba de plantões e tente de novo.',
      );
    }
    final extensao = arquivo.nome.split('.').last.toLowerCase();
    return switch (extensao) {
      'xlsx' => _lerXlsx(arquivo.bytes),
      'csv' => lerCsv(_decodificar(arquivo.bytes)),
      _ => throw const PlanilhaInvalida(
        'Formato não aceito. Escolha uma planilha .xlsx ou .csv.',
      ),
    };
  }

  // ---------------------------------------------------------------- .xlsx

  List<List<Object?>> _lerXlsx(List<int> bytes) {
    final Excel excel;
    try {
      excel = Excel.decodeBytes(bytes);
    } catch (_) {
      throw _naoLido;
    }
    if (excel.tables.isEmpty) throw _naoLido;

    final aba = _escolherAba(excel);
    return [
      for (final linha in aba.rows) [for (final c in linha) _celula(c?.value)],
    ];
  }

  /// A aba "Plantões" (relatório Completo exportado) ou a aba aberta.
  Sheet _escolherAba(Excel excel) {
    for (final MapEntry(:key, :value) in excel.tables.entries) {
      if (normalizarTexto(key) == 'plantoes') return value;
    }
    final padrao = excel.getDefaultSheet();
    return excel.tables[padrao] ?? excel.tables.values.first;
  }

  Object? _celula(CellValue? valor) => switch (valor) {
    null => null,
    TextCellValue() => valor.toString(),
    IntCellValue(:final value) => value,
    DoubleCellValue(:final value) => value,
    DateCellValue() => valor.asDateTimeLocal(),
    DateTimeCellValue() => valor.asDateTimeLocal(),
    FormulaCellValue(:final formula) =>
      formula.startsWith('=') ? formula : '=$formula',
    BoolCellValue() || TimeCellValue() => valor.toString(),
  };

  // ----------------------------------------------------------------- .csv

  /// UTF-8 (com ou sem BOM); se não for, Latin-1 (o "CSV" do Excel no
  /// Windows em português).
  String _decodificar(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return latin1.decode(bytes);
    }
  }
}

/// CSV do Excel/Sheets: separador `;`, `,` ou tab (o que mais aparece na
/// primeira linha preenchida, fora de aspas), aspas com `""`, quebra de linha
/// dentro de aspas, BOM opcional. Tira o `'` que a exportação põe antes de
/// texto que parece fórmula.
List<List<Object?>> lerCsv(String texto) {
  final conteudo = texto.startsWith('﻿') ? texto.substring(1) : texto;
  final separador = _detectarSeparador(conteudo);

  final linhas = <List<Object?>>[];
  var linha = <Object?>[];
  final celula = StringBuffer();
  var entreAspas = false;

  void fecharCelula() {
    linha.add(_limparCelula(celula.toString()));
    celula.clear();
  }

  void fecharLinha() {
    fecharCelula();
    linhas.add(linha);
    linha = <Object?>[];
  }

  for (var i = 0; i < conteudo.length; i++) {
    final c = conteudo[i];
    if (entreAspas) {
      if (c == '"') {
        if (i + 1 < conteudo.length && conteudo[i + 1] == '"') {
          celula.write('"');
          i++;
        } else {
          entreAspas = false;
        }
      } else {
        celula.write(c);
      }
    } else if (c == '"') {
      entreAspas = true;
    } else if (c == separador) {
      fecharCelula();
    } else if (c == '\r') {
      if (i + 1 < conteudo.length && conteudo[i + 1] == '\n') i++;
      fecharLinha();
    } else if (c == '\n') {
      fecharLinha();
    } else {
      celula.write(c);
    }
  }
  if (celula.isNotEmpty || linha.isNotEmpty) fecharLinha();
  return linhas;
}

String _detectarSeparador(String conteudo) {
  final primeira = conteudo
      .split(RegExp(r'\r?\n'))
      .firstWhere((l) => l.trim().isNotEmpty, orElse: () => '');
  final semAspas = primeira.replaceAll(RegExp(r'"[^"]*"'), '');
  const candidatos = [';', ',', '\t'];
  var melhor = ';';
  var maior = 0;
  for (final s in candidatos) {
    final n = s.allMatches(semAspas).length;
    if (n > maior) {
      maior = n;
      melhor = s;
    }
  }
  return melhor;
}

Object? _limparCelula(String bruto) {
  final t = bruto.trim();
  if (t.isEmpty) return null;
  if (RegExp(r"^'[=+\-@]").hasMatch(t)) return t.substring(1);
  return t;
}
