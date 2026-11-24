import 'dart:io';

import 'package:fin_control/features/plantoes/domain/entities/importacao.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_recebimento_repository.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/repositories/tipo_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/services/leitor_planilha.dart';
import 'package:fin_control/features/plantoes/domain/usecases/importacao_usecases.dart';
import 'package:fin_control/features/plantoes/domain/usecases/validar_observacao_lgpd_usecase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockTipos extends Mock implements TipoServicoRepository {}

class _MockPlantoes extends Mock implements IServicoRepository {}

class _MockRecebimentos extends Mock implements IRecebimentoRepository {}

class _MockLeitor extends Mock implements ILeitorPlanilha {}

const _uti = TipoServico(
  id: 'uti',
  usuarioId: 'u1',
  nome: 'UTI Walfredo',
  valorServico: 125,
);

LinhaImportacao _linha(
  int numero, {
  TipoServico? existente = _uti,
  String servico = 'UTI Walfredo',
  double esperado = 2400,
  double horas = 24,
  double recebido = 0,
  double glosaRec = 0,
  double glosaCont = 0,
  bool cancelado = false,
  SituacaoLinha situacao = SituacaoLinha.nova,
}) => LinhaImportacao(
  numero: numero,
  data: DateTime(2026, 10, numero),
  servico: servico,
  servicoExistente: existente,
  valorEsperado: esperado,
  horas: horas,
  recebido: recebido,
  glosaReconhecida: glosaRec,
  glosaContestada: glosaCont,
  competencia: DateTime(2026, 11),
  cancelado: cancelado,
  situacao: situacao,
);

PreviaImportacao _previa(List<LinhaImportacao> linhas) =>
    PreviaImportacao(nomeArquivo: 'p.xlsx', linhas: linhas, colunas: const []);

void main() {
  setUpAll(() {
    registerFallbackValue(<Servico>[]);
    registerFallbackValue(<TipoServico>[]);
    registerFallbackValue(<Recebimento>[]);
    registerFallbackValue(<String>[]);
    registerFallbackValue(_plantaoQualquer);
    registerFallbackValue(
      Recebimento(
        id: '',
        servicoId: '',
        valorRecebido: 0,
        competencia: DateTime(2026),
      ),
    );
    registerFallbackValue(const ArquivoPlanilha(nome: '', bytes: []));
  });

  late _MockTipos tipos;
  late _MockPlantoes plantoes;
  late _MockRecebimentos recebimentos;
  late ConfirmarImportacaoUseCase confirmar;
  var seq = 0;

  setUp(() {
    tipos = _MockTipos();
    plantoes = _MockPlantoes();
    recebimentos = _MockRecebimentos();
    seq = 0;
    confirmar = ConfirmarImportacaoUseCase(
      tipos,
      plantoes,
      recebimentos,
      gerarId: () => 'id${++seq}',
    );
    when(() => tipos.criarEmLote(any())).thenAnswer((_) async {});
    when(() => tipos.excluirVarios(any())).thenAnswer((_) async {});
    when(() => plantoes.registrarEmLote(any())).thenAnswer((_) async {});
    when(() => plantoes.excluirVarios(any())).thenAnswer((_) async {});
    when(() => recebimentos.criarEmLote(any())).thenAnswer((_) async {});
  });

  List<T> capturado<T>(dynamic Function() chamada) =>
      verify(chamada).captured.single as List<T>;

  group('ConfirmarImportacaoUseCase', () {
    test(
      'ordem: serviços → plantões → lançamentos, 1 requisição cada',
      () async {
        final r = await confirmar(
          usuarioId: 'u1',
          previa: _previa([
            _linha(1, recebido: 2400),
            _linha(2, existente: null, servico: 'Clínica São Lucas'),
          ]),
          duplicadasIncluidas: {},
        );

        verifyInOrder([
          () => tipos.criarEmLote(any()),
          () => plantoes.registrarEmLote(any()),
          () => recebimentos.criarEmLote(any()),
        ]);
        verifyNever(() => plantoes.registrar(any()));
        verifyNever(() => recebimentos.criar(any()));
        expect(r.plantoes, 2);
        expect(r.servicosCriados, 1);
      },
    );

    test(
      'plantão gravado com valor/hora, horas, competência e serviço',
      () async {
        await confirmar(
          usuarioId: 'u1',
          previa: _previa([
            _linha(1, esperado: 1500, horas: 12),
            _linha(
              2,
              existente: null,
              servico: ' Clínica São Lucas ',
              esperado: 1000,
              horas: 8,
            ),
          ]),
          duplicadasIncluidas: {},
        );

        final novos = capturado<TipoServico>(
          () => tipos.criarEmLote(captureAny()),
        );
        expect(novos.single.nome, 'Clínica São Lucas');
        expect(novos.single.valorServico, 125); // 1000 ÷ 8
        expect(novos.single.usuarioId, 'u1');

        final gravados = capturado<Servico>(
          () => plantoes.registrarEmLote(captureAny()),
        );
        expect(gravados[0].tipo, _uti);
        expect(gravados[0].valorHora, 125);
        expect(gravados[0].quantidade, 12);
        expect(gravados[0].status, StatusServico.pendente);
        expect(gravados[0].mesCompetencia, DateTime(2026, 11));
        expect(gravados[1].tipo.id, novos.single.id);
      },
    );

    test('serviço novo repetido em várias linhas é criado uma vez', () async {
      await confirmar(
        usuarioId: 'u1',
        previa: _previa([
          _linha(1, existente: null, servico: 'PS Clóvis'),
          _linha(2, existente: null, servico: 'ps clovis'),
        ]),
        duplicadasIncluidas: {},
      );
      final novos = capturado<TipoServico>(
        () => tipos.criarEmLote(captureAny()),
      );
      expect(novos, hasLength(1));
      final gravados = capturado<Servico>(
        () => plantoes.registrarEmLote(captureAny()),
      );
      expect(gravados.map((p) => p.tipo.id).toSet(), {novos.single.id});
    });

    group('RN-06 lançamentos', () {
      test(
        'recebido + glosa reconhecida = 1 lançamento no plantão certo',
        () async {
          await confirmar(
            usuarioId: 'u1',
            previa: _previa([
              _linha(1),
              _linha(2, recebido: 2000, glosaRec: 400),
            ]),
            duplicadasIncluidas: {},
          );
          final gravados = capturado<Servico>(
            () => plantoes.registrarEmLote(captureAny()),
          );
          final lancs = capturado<Recebimento>(
            () => recebimentos.criarEmLote(captureAny()),
          );
          expect(lancs, hasLength(1));
          final l = lancs.single;
          expect(l.servicoId, gravados[1].id);
          expect(l.valorRecebido, 2000);
          expect(l.valorGlosa, 400);
          expect(l.situacaoGlosa, SituacaoGlosa.reconhecida);
          expect(l.competencia, DateTime(2026, 11));
          expect(l.dataPagamento, isNull);
        },
      );

      test('glosa contestada vira um segundo lançamento com motivo', () async {
        await confirmar(
          usuarioId: 'u1',
          previa: _previa([_linha(1, recebido: 2000, glosaCont: 400)]),
          duplicadasIncluidas: {},
        );
        final lancs = capturado<Recebimento>(
          () => recebimentos.criarEmLote(captureAny()),
        );
        expect(lancs, hasLength(2));
        expect(lancs[0].valorRecebido, 2000);
        expect(lancs[0].situacaoGlosa, isNull);
        expect(lancs[1].valorRecebido, 0);
        expect(lancs[1].valorGlosa, 400);
        expect(lancs[1].situacaoGlosa, SituacaoGlosa.contestada);
        expect(
          lancs[1].motivoGlosa,
          ConfirmarImportacaoUseCase.motivoContestada,
        );
        for (final l in lancs) {
          expect(
            validarRecebimento(
              valorRecebido: l.valorRecebido,
              valorGlosa: l.valorGlosa,
              situacaoGlosa: l.situacaoGlosa,
              motivoGlosa: l.motivoGlosa,
            ),
            isEmpty,
          );
        }
      });

      test('cancelado entra cancelado e sem lançamento', () async {
        await confirmar(
          usuarioId: 'u1',
          previa: _previa([_linha(1, recebido: 2000, cancelado: true)]),
          duplicadasIncluidas: {},
        );
        final gravados = capturado<Servico>(
          () => plantoes.registrarEmLote(captureAny()),
        );
        expect(gravados.single.status, StatusServico.cancelado);
        final lancs = capturado<Recebimento>(
          () => recebimentos.criarEmLote(captureAny()),
        );
        expect(lancs, isEmpty);
      });
    });

    test('duplicadas só entram se marcadas; erros nunca', () async {
      final previa = _previa([
        _linha(1),
        _linha(2, situacao: SituacaoLinha.duplicada),
        _linha(3, situacao: SituacaoLinha.duplicada),
        _linha(4, situacao: SituacaoLinha.erro),
      ]);
      await confirmar(
        usuarioId: 'u1',
        previa: previa,
        duplicadasIncluidas: {3},
      );
      final gravados = capturado<Servico>(
        () => plantoes.registrarEmLote(captureAny()),
      );
      expect(gravados.map((p) => p.data.day), [1, 3]);
    });

    test('nada selecionado: nenhuma requisição', () async {
      final r = await confirmar(
        usuarioId: 'u1',
        previa: _previa([_linha(1, situacao: SituacaoLinha.duplicada)]),
        duplicadasIncluidas: {},
      );
      expect(r.plantoes, 0);
      verifyZeroInteractions(tipos);
      verifyZeroInteractions(plantoes);
      verifyZeroInteractions(recebimentos);
    });

    group('RN-08 tudo ou nada', () {
      final previa = _previa([
        _linha(1, recebido: 100),
        _linha(2, existente: null, servico: 'Nova'),
      ]);

      test('lançamentos falham: exclui plantões e serviços criados', () async {
        when(
          () => recebimentos.criarEmLote(any()),
        ).thenThrow(const SocketException('sem rede'));

        await expectLater(
          confirmar(usuarioId: 'u1', previa: previa, duplicadasIncluidas: {}),
          throwsA(isA<SocketException>()),
        );
        final gravados = capturado<Servico>(
          () => plantoes.registrarEmLote(captureAny()),
        );
        final novos = capturado<TipoServico>(
          () => tipos.criarEmLote(captureAny()),
        );
        verify(
          () => plantoes.excluirVarios([for (final p in gravados) p.id]),
        ).called(1);
        verify(() => tipos.excluirVarios([novos.single.id])).called(1);
      });

      test('plantões falham: exclui só os serviços criados', () async {
        when(
          () => plantoes.registrarEmLote(any()),
        ).thenThrow(const SocketException('sem rede'));

        await expectLater(
          confirmar(usuarioId: 'u1', previa: previa, duplicadasIncluidas: {}),
          throwsA(isA<SocketException>()),
        );
        verify(() => tipos.excluirVarios(['id1'])).called(1);
        verifyNever(() => recebimentos.criarEmLote(any()));
      });

      test('compensação também falha: diz quantos ficaram gravados', () async {
        when(
          () => recebimentos.criarEmLote(any()),
        ).thenThrow(const SocketException('sem rede'));
        when(
          () => plantoes.excluirVarios(any()),
        ).thenThrow(const SocketException('sem rede'));

        await expectLater(
          confirmar(usuarioId: 'u1', previa: previa, duplicadasIncluidas: {}),
          throwsA(
            isA<ImportacaoIncompleta>()
                .having((e) => e.plantoesGravados, 'gravados', 2)
                .having((e) => e.toString(), 'msg', contains('2 plantões')),
          ),
        );
      });
    });
  });

  group('PrepararImportacaoUseCase', () {
    test('lê o arquivo e cruza com serviços e plantões do usuário', () async {
      final leitor = _MockLeitor();
      const arquivo = ArquivoPlanilha(nome: 'p.csv', bytes: [1]);
      when(() => leitor.ler(arquivo)).thenReturn([
        ['Data', 'Local', 'Valor'],
        ['12/10/2026', 'uti walfredo', '1.500,00'],
        ['13/10/2026', 'UTI Walfredo', '1.500,00'],
      ]);
      when(() => tipos.getTiposServico('u1')).thenAnswer((_) async => [_uti]);
      when(() => plantoes.buscarPorUsuario('u1')).thenAnswer(
        (_) async => [
          Servico(
            id: 'p1',
            usuarioId: 'u1',
            tipo: _uti,
            data: DateTime(2026, 10, 12),
            valorHora: 125,
            quantidade: 12,
            valorRecebidoReal: 0,
            status: StatusServico.pendente,
          ),
        ],
      );

      final previa = await PrepararImportacaoUseCase(
        leitor,
        tipos,
        plantoes,
        const ValidarObservacaoLgpdUseCase(),
      )(usuarioId: 'u1', arquivo: arquivo);

      expect(previa.nomeArquivo, 'p.csv');
      expect(previa.linhas.map((l) => l.situacao), [
        SituacaoLinha.duplicada,
        SituacaoLinha.nova,
      ]);
      expect(previa.linhas.last.servicoExistente, _uti);
    });

    test('arquivo inválido não chega a buscar nada', () async {
      final leitor = _MockLeitor();
      when(
        () => leitor.ler(any()),
      ).thenThrow(const PlanilhaInvalida('O arquivo está vazio.'));

      await expectLater(
        PrepararImportacaoUseCase(
          leitor,
          tipos,
          plantoes,
          const ValidarObservacaoLgpdUseCase(),
        )(
          usuarioId: 'u1',
          arquivo: const ArquivoPlanilha(nome: 'a.csv', bytes: []),
        ),
        throwsA(isA<PlanilhaInvalida>()),
      );
      verifyZeroInteractions(tipos);
      verifyZeroInteractions(plantoes);
    });
  });
}

final _plantaoQualquer = Servico(
  id: '',
  usuarioId: '',
  tipo: _uti,
  data: DateTime(2026),
  valorHora: 0,
  quantidade: 0,
  valorRecebidoReal: 0,
  status: StatusServico.pendente,
);
