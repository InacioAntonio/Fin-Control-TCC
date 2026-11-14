import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/relatorios/domain/entities/exportacao.dart';
import 'package:fin_control/features/relatorios/domain/usecases/montar_exportacao_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockServicoRepository extends Mock implements IServicoRepository {}

final _plantao = Servico(
  id: 'A',
  usuarioId: 'u1',
  tipo: const TipoServico(
    id: 'uti',
    usuarioId: 'u1',
    nome: 'UTI Walfredo 12h',
    valorServico: 1500,
  ),
  data: DateTime(2026, 10, 5),
  valorHora: 125,
  quantidade: 12,
  valorRecebidoReal: 0,
  status: StatusServico.pendente,
);

FiltroExportacao _filtro({
  TipoRelatorio relatorio = TipoRelatorio.plantoes,
  DateTime? ate,
  FormatoArquivo formato = FormatoArquivo.xlsx,
}) => FiltroExportacao(
  relatorio: relatorio,
  mesInicial: DateTime(2026, 10),
  mesFinal: ate ?? DateTime(2026, 10),
  formato: formato,
  servicos: const {'uti': 'UTI Walfredo 12h'},
);

void main() {
  late _MockServicoRepository repo;
  late MontarExportacaoUseCase useCase;

  setUp(() {
    repo = _MockServicoRepository();
    useCase = MontarExportacaoUseCase(
      repo,
      agora: () => DateTime(2026, 11, 14, 9, 5),
    );
  });

  test('Plantões: uma busca, uma tabela, nome do arquivo e rodapé', () async {
    when(() => repo.buscarPorUsuario('u1')).thenAnswer((_) async => [_plantao]);

    final planilha = await useCase(usuarioId: 'u1', filtro: _filtro());

    verify(() => repo.buscarPorUsuario('u1')).called(1);
    expect(planilha.nomeArquivo, 'fincontrol_plantoes_2026-10.xlsx');
    expect(planilha.tabelas.single.nome, 'Plantões');
    expect(planilha.tabelas.single.linhas, hasLength(1));
    expect(planilha.rodape, [
      'Fin-Control · Plantões · out/2026 · Serviços: UTI Walfredo 12h · Status: Todos',
      'Gerado em 14/11/2026 09:05',
    ]);
  });

  test('filtro inválido: erro claro e nenhuma busca', () async {
    await expectLater(
      useCase(
        usuarioId: 'u1',
        filtro: _filtro(ate: DateTime(2026, 9)),
      ),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'mensagem',
          'Exception: O mês final não pode ser antes do inicial.',
        ),
      ),
    );
    verifyNever(() => repo.buscarPorUsuario(any()));
  });

  test('falha na busca: o erro original sobe, sem planilha', () async {
    final falha = Exception('sem rede');
    when(() => repo.buscarPorUsuario('u1')).thenThrow(falha);

    await expectLater(
      useCase(usuarioId: 'u1', filtro: _filtro()),
      throwsA(same(falha)),
    );
  });

  test('relatório das próximas fatias: erro claro, nenhuma busca', () async {
    await expectLater(
      useCase(
        usuarioId: 'u1',
        filtro: _filtro(relatorio: TipoRelatorio.despesas),
      ),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'mensagem',
          contains('"Despesas" ainda não está disponível'),
        ),
      ),
    );
    verifyNever(() => repo.buscarPorUsuario(any()));
  });
}
