import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/entities/tabela_exportacao.dart';
import 'package:fin_control/features/relatorios/domain/services/codificador_planilha.dart';
import 'package:fin_control/features/relatorios/domain/services/compartilhador_arquivo.dart';
import 'package:fin_control/features/relatorios/domain/usecases/exportar_relatorio_usecase.dart';
import 'package:fin_control/features/relatorios/domain/usecases/montar_exportacao_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockMontar extends Mock implements MontarExportacaoUseCase {}

class _MockCodificador extends Mock implements ICodificadorPlanilha {}

class _MockCompartilhador extends Mock implements ICompartilhadorArquivo {}

final _planilha = PlanilhaExportacao(
  nomeArquivo: 'fincontrol_plantoes_2026-10.csv',
  tabelas: [
    TabelaExportacao(nome: 'Plantões', colunas: const ['A'], linhas: const []),
  ],
  rodape: const [],
);

FiltroExportacao _filtro(FormatoArquivo formato) => FiltroExportacao(
  relatorio: TipoRelatorio.plantoes,
  mesInicial: DateTime(2026, 10),
  mesFinal: DateTime(2026, 10),
  formato: formato,
);

void main() {
  late _MockMontar montar;
  late _MockCodificador xlsx;
  late _MockCodificador csv;
  late _MockCompartilhador compartilhador;
  late ExportarRelatorioUseCase useCase;

  setUpAll(() {
    registerFallbackValue(_planilha);
    registerFallbackValue(_filtro(FormatoArquivo.xlsx));
    registerFallbackValue(const ArquivoExportado(nome: 'x', bytes: []));
  });

  setUp(() {
    montar = _MockMontar();
    xlsx = _MockCodificador();
    csv = _MockCodificador();
    compartilhador = _MockCompartilhador();
    useCase = ExportarRelatorioUseCase(montar, {
      FormatoArquivo.xlsx: xlsx,
      FormatoArquivo.csv: csv,
    }, compartilhador);
    when(
      () => compartilhador.compartilhar(any()),
    ).thenAnswer((_) async => true);
  });

  test('gera no formato escolhido e compartilha o arquivo certo', () async {
    final filtro = _filtro(FormatoArquivo.csv);
    when(
      () => montar(usuarioId: 'u1', filtro: filtro),
    ).thenAnswer((_) async => _planilha);
    when(() => csv.codificar(_planilha)).thenReturn([1, 2, 3]);

    final arquivo = await useCase(usuarioId: 'u1', filtro: filtro);

    expect(arquivo!.nome, 'fincontrol_plantoes_2026-10.csv');
    expect(arquivo.bytes, [1, 2, 3]);
    final enviado =
        verify(() => compartilhador.compartilhar(captureAny())).captured.single
            as ArquivoExportado;
    expect(enviado.nome, 'fincontrol_plantoes_2026-10.csv');
    expect(enviado.bytes, [1, 2, 3]);
    verifyNever(() => xlsx.codificar(any()));
  });

  test('compartilhar fechado sem escolher: devolve null', () async {
    when(
      () => montar(
        usuarioId: any(named: 'usuarioId'),
        filtro: any(named: 'filtro'),
      ),
    ).thenAnswer((_) async => _planilha);
    when(() => xlsx.codificar(_planilha)).thenReturn([9]);
    when(
      () => compartilhador.compartilhar(any()),
    ).thenAnswer((_) async => false);

    expect(
      await useCase(usuarioId: 'u1', filtro: _filtro(FormatoArquivo.xlsx)),
      isNull,
    );
  });

  test('falha ao montar: erro original sobe e nada é compartilhado', () async {
    final falha = Exception('sem rede');
    when(
      () => montar(
        usuarioId: any(named: 'usuarioId'),
        filtro: any(named: 'filtro'),
      ),
    ).thenThrow(falha);

    await expectLater(
      useCase(usuarioId: 'u1', filtro: _filtro(FormatoArquivo.xlsx)),
      throwsA(same(falha)),
    );
    verifyNever(() => xlsx.codificar(any()));
    verifyNever(() => compartilhador.compartilhar(any()));
  });

  test('falha ao compartilhar: o erro sobe', () async {
    when(
      () => montar(
        usuarioId: any(named: 'usuarioId'),
        filtro: any(named: 'filtro'),
      ),
    ).thenAnswer((_) async => _planilha);
    when(() => xlsx.codificar(_planilha)).thenReturn([9]);
    final falha = Exception('sem espaço');
    when(() => compartilhador.compartilhar(any())).thenThrow(falha);

    await expectLater(
      useCase(usuarioId: 'u1', filtro: _filtro(FormatoArquivo.xlsx)),
      throwsA(same(falha)),
    );
  });

  test('formato sem codificador: StateError antes de buscar dados', () async {
    final semCsv = ExportarRelatorioUseCase(montar, {
      FormatoArquivo.xlsx: xlsx,
    }, compartilhador);
    await expectLater(
      semCsv(usuarioId: 'u1', filtro: _filtro(FormatoArquivo.csv)),
      throwsStateError,
    );
    verifyNever(
      () => montar(
        usuarioId: any(named: 'usuarioId'),
        filtro: any(named: 'filtro'),
      ),
    );
  });
}
