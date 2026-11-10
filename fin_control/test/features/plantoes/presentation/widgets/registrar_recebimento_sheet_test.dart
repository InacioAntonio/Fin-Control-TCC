import 'dart:async';

import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/confirmar_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_recebimento_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class MockConfirmar extends Mock implements ConfirmarRecebimentoUseCase {}

class _FakeServico extends Fake implements Servico {}

void main() {
  late MockConfirmar confirmar;
  var confirmados = 0;

  final servico = Servico(
    id: 's1',
    usuarioId: 'u1',
    tipo: const TipoServico(
      id: 't1',
      usuarioId: 'u1',
      nome: 'Hospital Central',
      valorServico: 100,
    ),
    data: DateTime(2026, 10, 10),
    valorHora: 100,
    quantidade: 12,
    valorRecebidoReal: 0,
    status: StatusServico.pendente,
  );

  setUpAll(() {
    registerFallbackValue(_FakeServico());
    return initializeDateFormatting('pt_BR');
  });

  setUp(() async {
    confirmar = MockConfirmar();
    confirmados = 0;
    await getIt.reset();
    getIt.registerSingleton<ConfirmarRecebimentoUseCase>(confirmar);
  });

  tearDown(() async => getIt.reset());

  Widget app() => ProviderScope(
    retry: semRetryAutomatico,
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  body: SingleChildScrollView(
                    child: RegistrarRecebimentoSheet(
                      servico: servico,
                      onConfirmado: () => confirmados++,
                    ),
                  ),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    ),
  );

  Future<void> abrir(WidgetTester t) async {
    await t.pumpWidget(app());
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  When<Future<StatusServico>> stub() => when(
    () => confirmar(
      servico: any(named: 'servico'),
      valorRecebido: any(named: 'valorRecebido'),
      glosa: any(named: 'glosa'),
      observacoes: any(named: 'observacoes'),
      notaFiscal: any(named: 'notaFiscal'),
      mesCompetencia: any(named: 'mesCompetencia'),
    ),
  );

  Future<void> confirmarClick(WidgetTester t) async {
    await t.ensureVisible(find.text('Confirmar Recebimento'));
    await t.tap(find.text('Confirmar Recebimento'));
  }

  group('RegistrarRecebimentoSheet - estados', () {
    testWidgets('valor vazio: erro no campo e use case nao e chamado', (
      t,
    ) async {
      await abrir(t);
      await confirmarClick(t);
      await t.pump();

      expect(
        find.text('Informe um valor recebido válido maior que zero'),
        findsWidgets,
      );
      verifyNever(
        () => confirmar(
          servico: any(named: 'servico'),
          valorRecebido: any(named: 'valorRecebido'),
          glosa: any(named: 'glosa'),
        ),
      );
    });

    testWidgets('loading: indicador visivel; depois sucesso fecha o sheet', (
      t,
    ) async {
      final completer = Completer<StatusServico>();
      stub().thenAnswer((_) => completer.future);

      await abrir(t);
      await t.enterText(find.byType(TextField).at(0), '1200');
      await confirmarClick(t);
      await t.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(StatusServico.pago);
      await t.pumpAndSettle();

      expect(find.byType(RegistrarRecebimentoSheet), findsNothing);
      expect(confirmados, 1);
    });

    testWidgets('erro: mensagem amigavel, sheet permanece e botao volta', (
      t,
    ) async {
      stub().thenThrow(Exception('Banco indisponível'));

      await abrir(t);
      await t.enterText(find.byType(TextField).at(0), '1200');
      await confirmarClick(t);
      await t.pumpAndSettle();

      expect(find.text('Banco indisponível'), findsOneWidget);
      expect(find.byType(RegistrarRecebimentoSheet), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(confirmados, 0);
    });
  });
}
