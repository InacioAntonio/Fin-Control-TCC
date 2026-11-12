import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/plantoes/domain/entities/recebimento.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/recebimento_usecases.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/recebimento_form_sheet.dart';

class MockRegistrar extends Mock implements RegistrarRecebimentoUseCase {}

class MockEditar extends Mock implements EditarRecebimentoUseCase {}

void main() {
  late MockRegistrar registrar;
  late MockEditar editar;

  const tipo = TipoServico(
    id: 't1',
    usuarioId: 'u1',
    nome: 'UTI',
    valorServico: 0,
  );
  final servico = Servico(
    id: 's1',
    usuarioId: 'u1',
    tipo: tipo,
    data: DateTime(2026, 10, 28),
    mesCompetencia: DateTime(2026, 11),
    valorHora: 900,
    quantidade: 1,
    valorRecebidoReal: 0,
    status: StatusServico.pendente,
  );

  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
    registerFallbackValue(servico);
    registerFallbackValue(
      Recebimento(
        id: 'x',
        servicoId: 's1',
        valorRecebido: 1,
        competencia: DateTime(2026, 11),
      ),
    );
  });

  setUp(() async {
    registrar = MockRegistrar();
    editar = MockEditar();
    await getIt.reset();
    getIt.registerSingleton<RegistrarRecebimentoUseCase>(registrar);
    getIt.registerSingleton<EditarRecebimentoUseCase>(editar);
    when(
      () => registrar(
        servico: any(named: 'servico'),
        valorRecebido: any(named: 'valorRecebido'),
        valorGlosa: any(named: 'valorGlosa'),
        situacaoGlosa: any(named: 'situacaoGlosa'),
        motivoGlosa: any(named: 'motivoGlosa'),
        dataPagamento: any(named: 'dataPagamento'),
        competencia: any(named: 'competencia'),
        notaFiscal: any(named: 'notaFiscal'),
        observacoes: any(named: 'observacoes'),
      ),
    ).thenAnswer((_) async {});
    when(() => editar(any())).thenAnswer((_) async {});
  });

  tearDown(() async => getIt.reset());

  Widget app({Recebimento? existente}) => ProviderScope(
    retry: semRetryAutomatico,
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: RecebimentoFormSheet(servico: servico, existente: existente),
        ),
      ),
    ),
  );

  Future<void> digita(WidgetTester t, String rotulo, String texto) async {
    final campo = find.widgetWithText(TextField, rotulo);
    await t.ensureVisible(campo);
    await t.enterText(campo, texto);
    await t.pump();
  }

  Future<void> confirma(WidgetTester t, String rotulo) async {
    await t.ensureVisible(find.text(rotulo));
    await t.tap(find.text(rotulo));
    await t.pumpAndSettle();
  }

  testWidgets('valor e glosa vazios: erro no campo e nada é gravado', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await confirma(tester, 'Registrar pagamento');

    expect(
      find.text('Informe o valor recebido ou o valor da glosa'),
      findsOneWidget,
    );
    verifyNever(
      () => registrar(
        servico: any(named: 'servico'),
        valorRecebido: any(named: 'valorRecebido'),
      ),
    );
  });

  testWidgets('glosa pede a situação; contestada pede o motivo', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await digita(tester, 'Valor recebido', '800');
    await digita(tester, 'Glosa / valor retido (opcional)', '100');

    await confirma(tester, 'Registrar pagamento');
    expect(
      find.text('Diga se você reconhece ou contesta a glosa'),
      findsOneWidget,
    );

    await tester.tap(find.text('Vou contestar'));
    await tester.pumpAndSettle();
    await confirma(tester, 'Registrar pagamento');
    expect(find.text('Descreva o motivo da contestação'), findsOneWidget);
  });

  testWidgets('contestada com motivo grava com glosa, situação e motivo', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await digita(tester, 'Valor recebido', '800');
    await digita(tester, 'Glosa / valor retido (opcional)', '100');
    await tester.tap(find.text('Vou contestar'));
    await tester.pumpAndSettle();
    await digita(tester, 'Motivo da contestação', 'hora extra não paga');

    await confirma(tester, 'Registrar pagamento');

    final chamada = verify(
      () => registrar(
        servico: any(named: 'servico'),
        valorRecebido: captureAny(named: 'valorRecebido'),
        valorGlosa: captureAny(named: 'valorGlosa'),
        situacaoGlosa: captureAny(named: 'situacaoGlosa'),
        motivoGlosa: captureAny(named: 'motivoGlosa'),
        dataPagamento: any(named: 'dataPagamento'),
        competencia: captureAny(named: 'competencia'),
        notaFiscal: any(named: 'notaFiscal'),
        observacoes: any(named: 'observacoes'),
      ),
    )..called(1);
    expect(chamada.captured, [
      800.0,
      100.0,
      SituacaoGlosa.contestada,
      'hora extra não paga',
      DateTime(2026, 11), // competência do plantão por padrão
    ]);
  });

  testWidgets('edição vem preenchida e salva pelo caso de uso de editar', (
    tester,
  ) async {
    final existente = Recebimento(
      id: 'r1',
      servicoId: 's1',
      valorRecebido: 500,
      dataPagamento: DateTime(2026, 11, 5),
      competencia: DateTime(2026, 11),
    );
    await tester.pumpWidget(app(existente: existente));

    expect(find.widgetWithText(TextField, '500,00'), findsOneWidget);

    await digita(tester, 'Valor recebido', '900');
    await confirma(tester, 'Salvar alterações');

    final r = verify(() => editar(captureAny())).captured.single as Recebimento;
    expect(r.id, 'r1');
    expect(r.valorRecebido, 900);
  });
}
