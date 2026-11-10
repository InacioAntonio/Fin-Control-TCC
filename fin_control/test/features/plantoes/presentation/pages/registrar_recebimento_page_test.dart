import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/confirmar_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/pages/registrar_recebimento_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

class MockConfirmar extends Mock implements ConfirmarRecebimentoUseCase {}

class _FakeServico extends Fake implements Servico {}

void main() {
  late MockConfirmar confirmar;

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
    await getIt.reset();
    getIt.registerSingleton<ConfirmarRecebimentoUseCase>(confirmar);
  });

  tearDown(() async => getIt.reset());

  Widget app() => ProviderScope(
    retry: semRetryAutomatico,
    child: MaterialApp(home: RegistrarRecebimentoPage(servico: servico)),
  );

  testWidgets(
    'valor vazio: erro no proprio campo, sem snackbar e sem chamada',
    (t) async {
      await t.pumpWidget(app());
      await t.ensureVisible(find.text('Confirmar Recebimento'));
      await t.tap(find.text('Confirmar Recebimento'));
      await t.pump();

      expect(
        find.text('Informe um valor recebido válido maior que zero'),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      verifyNever(
        () => confirmar(
          servico: any(named: 'servico'),
          valorRecebido: any(named: 'valorRecebido'),
          glosa: any(named: 'glosa'),
        ),
      );
    },
  );

  testWidgets('digitar o valor limpa o erro do campo', (t) async {
    await t.pumpWidget(app());
    await t.ensureVisible(find.text('Confirmar Recebimento'));
    await t.tap(find.text('Confirmar Recebimento'));
    await t.pump();

    await t.enterText(find.byType(TextField).at(0), '1');
    await t.pump();

    expect(
      find.text('Informe um valor recebido válido maior que zero'),
      findsNothing,
    );
  });
}
