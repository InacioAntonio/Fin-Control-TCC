/// Célula tipada de uma planilha exportada. O codificador grava cada tipo no
/// formato nativo (número, data, texto), para o Excel calcular sem converter.
sealed class CelulaExportacao {
  const CelulaExportacao();

  /// Texto livre; nulo ou só espaços vira [CelulaVazia].
  static CelulaExportacao texto(String? valor) {
    final t = valor?.trim();
    return (t == null || t.isEmpty) ? const CelulaVazia() : CelulaTexto(t);
  }
}

final class CelulaTexto extends CelulaExportacao {
  final String valor;
  const CelulaTexto(this.valor);

  @override
  bool operator ==(Object other) =>
      other is CelulaTexto && other.valor == valor;
  @override
  int get hashCode => Object.hash(CelulaTexto, valor);
  @override
  String toString() => 'Texto($valor)';
}

/// Valor em R$, arredondado em centavos.
final class CelulaMoeda extends CelulaExportacao {
  final double valor;
  CelulaMoeda(num valor) : valor = _centavos(valor);

  static double _centavos(num v) {
    if (!v.isFinite) throw ArgumentError.value(v, 'valor', 'Valor inválido');
    // `+ 0.0` normaliza -0.0 (ex.: -0,001 arredondado) para 0.0.
    return (v * 100).round() / 100 + 0.0;
  }

  @override
  bool operator ==(Object other) =>
      other is CelulaMoeda && other.valor == valor;
  @override
  int get hashCode => Object.hash(CelulaMoeda, valor);
  @override
  String toString() => 'Moeda($valor)';
}

/// Número sem unidade monetária (horas, quantidade).
final class CelulaNumero extends CelulaExportacao {
  final num valor;
  CelulaNumero(this.valor) {
    if (!valor.isFinite) {
      throw ArgumentError.value(valor, 'valor', 'Número inválido');
    }
  }

  @override
  bool operator ==(Object other) =>
      other is CelulaNumero && other.valor == valor;
  @override
  int get hashCode => Object.hash(CelulaNumero, valor);
  @override
  String toString() => 'Numero($valor)';
}

/// Data do dia (sem hora).
final class CelulaData extends CelulaExportacao {
  final DateTime valor;
  CelulaData(DateTime data) : valor = DateTime(data.year, data.month, data.day);

  @override
  bool operator ==(Object other) => other is CelulaData && other.valor == valor;
  @override
  int get hashCode => Object.hash(CelulaData, valor);
  @override
  String toString() => 'Data($valor)';
}

/// Mês de competência: data no dia 1, exibida como MM/AAAA.
final class CelulaCompetencia extends CelulaExportacao {
  final DateTime valor;
  CelulaCompetencia(DateTime mes) : valor = DateTime(mes.year, mes.month);

  @override
  bool operator ==(Object other) =>
      other is CelulaCompetencia && other.valor == valor;
  @override
  int get hashCode => Object.hash(CelulaCompetencia, valor);
  @override
  String toString() => 'Competencia($valor)';
}

final class CelulaVazia extends CelulaExportacao {
  const CelulaVazia();

  @override
  bool operator ==(Object other) => other is CelulaVazia;
  @override
  int get hashCode => (CelulaVazia).hashCode;
  @override
  String toString() => 'Vazia';
}

/// Uma tabela pronta para gravar: cabeçalho na linha 1, dados, total opcional.
/// Vira uma aba no .xlsx ou o arquivo inteiro no .csv.
class TabelaExportacao {
  static final _caracteresProibidosNaAba = RegExp(r'[\\/?*\[\]:]');

  final String nome;
  final List<String> colunas;
  final List<List<CelulaExportacao>> linhas;
  final List<CelulaExportacao>? total;

  TabelaExportacao({
    required this.nome,
    required this.colunas,
    required this.linhas,
    this.total,
  }) {
    if (nome.isEmpty ||
        nome.length > 31 ||
        _caracteresProibidosNaAba.hasMatch(nome)) {
      throw ArgumentError.value(nome, 'nome', 'Nome de aba inválido no Excel');
    }
    for (final (i, linha) in linhas.indexed) {
      if (linha.length != colunas.length) {
        throw ArgumentError(
          'Linha ${i + 1} de "$nome" tem ${linha.length} células; '
          'esperado ${colunas.length}.',
        );
      }
    }
    if (total != null && total!.length != colunas.length) {
      throw ArgumentError(
        'Total de "$nome" tem ${total!.length} células; '
        'esperado ${colunas.length}.',
      );
    }
  }
}

/// Resultado da montagem: o que o codificador grava e o nome do arquivo.
class PlanilhaExportacao {
  final String nomeArquivo;
  final List<TabelaExportacao> tabelas;

  /// Linhas do rodapé do .xlsx (RF-10); o .csv não usa.
  final List<String> rodape;

  const PlanilhaExportacao({
    required this.nomeArquivo,
    required this.tabelas,
    required this.rodape,
  });
}

/// Arquivo pronto: nome (RF-09) e conteúdo.
class ArquivoExportado {
  final String nome;
  final List<int> bytes;

  const ArquivoExportado({required this.nome, required this.bytes});
}
