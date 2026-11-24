import 'package:fin_control/core/reactive/retry_policy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/core/di/injection.dart';
import 'package:fin_control/features/plantoes/domain/entities/resultado_registro_plantao.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/get_tipos_servico_usecase.dart';
import 'package:fin_control/features/auth/domain/usecases/get_usuario_atual_usecase.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/registrar_plantao_sheet.dart';
import 'package:fin_control/features/auth/domain/entities/usuario.dart';
import 'package:fin_control/shared/widgets/atoms/clinical_text_field.dart';

class MockRegistrarPlantaoUseCase extends Mock
    implements RegistrarPlantaoUseCase {}

class MockGetTiposServicoUseCase extends Mock
    implements GetTiposServicoUseCase {}

class MockGetUsuarioAtualUseCase extends Mock
    implements GetUsuarioAtualUseCase {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const TipoServico(
        id: 'fallback',
        usuarioId: 'u',
        nome: 'x',
        valorServico: 0,
      ),
    );
    registerFallbackValue(DateTime(2026));
  });

  late MockRegistrarPlantaoUseCase mockRegistrarPlantao;
  late MockGetTiposServicoUseCase mockGetTiposServico;
  late MockGetUsuarioAtualUseCase mockGetUsuarioAtual;

  const tipoServico = TipoServico(
    id: 'tipo-1',
    usuarioId: 'u1',
    nome: 'Hospital Regional',
    valorServico: 100.0,
    valorDesconto: 0.0,
  );

  setUp(() {
    mockRegistrarPlantao = MockRegistrarPlantaoUseCase();
    mockGetTiposServico = MockGetTiposServicoUseCase();
    mockGetUsuarioAtual = MockGetUsuarioAtualUseCase();

    if (getIt.isRegistered<RegistrarPlantaoUseCase>()) {
      getIt.unregister<RegistrarPlantaoUseCase>();
    }
    if (getIt.isRegistered<GetTiposServicoUseCase>()) {
      getIt.unregister<GetTiposServicoUseCase>();
    }
    if (getIt.isRegistered<GetUsuarioAtualUseCase>()) {
      getIt.unregister<GetUsuarioAtualUseCase>();
    }

    getIt.registerSingleton<RegistrarPlantaoUseCase>(mockRegistrarPlantao);
    getIt.registerSingleton<GetTiposServicoUseCase>(mockGetTiposServico);
    getIt.registerSingleton<GetUsuarioAtualUseCase>(mockGetUsuarioAtual);

    when(() => mockGetUsuarioAtual()).thenAnswer(
      (_) async =>
          const Usuario(id: 'u1', email: 'test@med.com', nome: 'Dr. Teste'),
    );
    when(
      () => mockGetTiposServico(any()),
    ).thenAnswer((_) async => [tipoServico]);
  });

  tearDown(() {
    getIt.reset();
  });

  Widget buildTestWidget({TipoServico? servico}) {
    return ProviderScope(
      retry: semRetryAutomatico,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RegistrarPlantaoSheet(tipoServico: servico),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'deve calcular valorHora automaticamente ao digitar Valor Total',
    (tester) async {
      await tester.pumpWidget(buildTestWidget(servico: tipoServico));
      await tester.pumpAndSettle();

      // Duração inicial é 12
      // Digita 1200 no Valor Total do Plantão
      final totalField = find.widgetWithText(TextField, '1.200,00');
      expect(totalField, findsOneWidget);

      // Altera o valor total para 2400
      await tester.enterText(totalField, '2400');
      await tester.pumpAndSettle();

      // Valor/hora deve atualizar para 200.00 (2400 / 12)
      final horaField = find.widgetWithText(TextField, '200,00');
      expect(horaField, findsOneWidget);
    },
  );

  testWidgets(
    'deve calcular valorTotal automaticamente ao digitar Valor por Hora',
    (tester) async {
      await tester.pumpWidget(buildTestWidget(servico: tipoServico));
      await tester.pumpAndSettle();

      final horaField = find.widgetWithText(TextField, '100,00');
      expect(horaField, findsOneWidget);

      // Altera valor/hora para 150
      await tester.enterText(horaField, '150');
      await tester.pumpAndSettle();

      // Valor Total deve atualizar para 1800.00 (150 * 12)
      final totalField = find.widgetWithText(TextField, '1.800,00');
      expect(totalField, findsOneWidget);
    },
  );

  testWidgets(
    'deve exibir campo de colega apenas quando selecionado Cobertura / Troca',
    (tester) async {
      await tester.pumpWidget(buildTestWidget(servico: tipoServico));
      await tester.pumpAndSettle();

      // Inicialmente não tem o campo de colega
      expect(find.text('Médico(a) Substituído(a) / Colega'), findsNothing);

      // Clica no botão de "Cobertura / Troca"
      await tester.tap(find.text('Cobertura / Troca'));
      await tester.pumpAndSettle();

      // Agora o campo de colega deve estar visível
      expect(find.text('Médico(a) Substituído(a) / Colega'), findsOneWidget);

      // Clica de volta em "Fixo"
      await tester.tap(find.text('Fixo'));
      await tester.pumpAndSettle();

      // O campo de colega some novamente
      expect(find.text('Médico(a) Substituído(a) / Colega'), findsNothing);
    },
  );

  group('Anti-Loading Infinito de Hospitais', () {
    testWidgets(
      'desaparece "Carregando hospitais..." e renderiza Dropdown quando há tipos cadastrados',
      (tester) async {
        when(
          () => mockGetTiposServico(any()),
        ).thenAnswer((_) async => [tipoServico]);

        await tester.pumpWidget(buildTestWidget());

        // Antes do pumpAndSettle está em loading
        expect(find.text('Carregando hospitais...'), findsOneWidget);

        await tester.pumpAndSettle();

        // Após resolução, loading desaparece e Dropdown é renderizado com o serviço
        expect(find.text('Carregando hospitais...'), findsNothing);
        expect(find.text('Hospital / Local de trabalho'), findsOneWidget);
        expect(find.text('Selecione a unidade hospitalar'), findsOneWidget);
      },
    );

    testWidgets(
      'desaparece "Carregando hospitais..." e exibe aviso com botão de cadastrar quando lista é vazia',
      (tester) async {
        when(() => mockGetTiposServico(any())).thenAnswer((_) async => []);

        await tester.pumpWidget(buildTestWidget());

        expect(find.text('Carregando hospitais...'), findsOneWidget);

        await tester.pumpAndSettle();

        // NÃO fica travado em loading; exibe aviso claro e botão de cadastrar
        expect(find.text('Carregando hospitais...'), findsNothing);
        expect(find.text('Nenhum hospital/serviço cadastrado'), findsOneWidget);
        expect(find.text('Cadastrar'), findsOneWidget);
      },
    );

    testWidgets(
      'desaparece "Carregando hospitais..." e exibe mensagem de erro com retry se falhar',
      (tester) async {
        when(
          () => mockGetTiposServico(any()),
        ).thenAnswer((_) => Future.error(Exception('Erro de rede')));

        await tester.pumpWidget(buildTestWidget());
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('Carregando hospitais...'), findsNothing);
        expect(find.text('Erro ao carregar hospitais.'), findsOneWidget);
        expect(find.text('Tentar novamente'), findsOneWidget);

        when(
          () => mockGetTiposServico(any()),
        ).thenAnswer((_) async => [tipoServico]);
        await tester.tap(find.text('Tentar novamente'));
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.text('Erro ao carregar hospitais.'), findsNothing);
        expect(find.text('Hospital / Local de trabalho'), findsOneWidget);
      },
    );

    testWidgets(
      'exibe mensagens inline com Zod ao tentar salvar sem preencher campos obrigatórios',
      (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Encontra o campo de duração do plantão e limpa o valor padrão '12'
        final duracaoFinder = find.widgetWithText(
          ClinicalTextField,
          'Duração do Plantão',
        );
        await tester.ensureVisible(duracaoFinder);
        await tester.enterText(duracaoFinder, '');
        await tester.pump();

        // Rola até o botão e clica em Salvar Plantão
        await tester.ensureVisible(find.text('Salvar Plantão'));
        await tester.tap(find.text('Salvar Plantão'));
        await tester.pump();

        // Deve exibir as mensagens de erro nos campos correspondentes
        expect(
          find.text('Selecione um hospital ou local de trabalho'),
          findsWidgets,
        );
        expect(
          find.text('A duração do plantão deve ser maior que zero (ex: 12h)'),
          findsOneWidget,
        );
        expect(
          find.text('Preencha o valor do plantão (total ou por hora)'),
          findsWidgets,
        );
      },
    );
  });

  group('Aviso de plantão parecido', () {
    final existente = Servico(
      id: 'existente',
      usuarioId: 'u1',
      tipo: tipoServico,
      data: DateTime(2026, 5, 22),
      valorHora: 150,
      quantidade: 1,
      valorRecebidoReal: 150,
      status: StatusServico.pago,
    );

    void stubRegistrar({
      required Future<ResultadoRegistroPlantao> Function(bool confirmar) fn,
    }) {
      when(
        () => mockRegistrarPlantao(
          tipoServico: any(named: 'tipoServico'),
          data: any(named: 'data'),
          quantidade: any(named: 'quantidade'),
          valorHora: any(named: 'valorHora'),
          tipoPlantao: any(named: 'tipoPlantao'),
          origemPlantao: any(named: 'origemPlantao'),
          percentualDesconto: any(named: 'percentualDesconto'),
          observacoes: any(named: 'observacoes'),
          confirmarSemelhante: any(named: 'confirmarSemelhante'),
        ),
      ).thenAnswer(
        (inv) => fn(inv.namedArguments[#confirmarSemelhante] as bool),
      );
    }

    Future<void> salvar(WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget(servico: tipoServico));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Salvar Plantão'));
      await tester.tap(find.text('Salvar Plantão'));
      await tester.pumpAndSettle();
    }

    testWidgets('semelhante: abre o modal de alerta com os dados', (
      tester,
    ) async {
      stubRegistrar(
        fn: (confirmar) async => confirmar
            ? const PlantaoRegistrado()
            : PlantaoSemelhanteEncontrado([existente]),
      );

      await salvar(tester);

      expect(find.text('Plantão parecido já cadastrado'), findsOneWidget);
      expect(find.textContaining('1h'), findsWidgets);
      expect(find.textContaining('Pago'), findsOneWidget);
      expect(find.text('Cadastrar mesmo assim'), findsOneWidget);
    });

    testWidgets('Cancelar: fecha o modal e mantém o formulário', (
      tester,
    ) async {
      stubRegistrar(
        fn: (confirmar) async => PlantaoSemelhanteEncontrado([existente]),
      );

      await salvar(tester);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(find.text('Plantão parecido já cadastrado'), findsNothing);
      expect(find.text('Salvar Plantão'), findsOneWidget);
      verify(
        () => mockRegistrarPlantao(
          tipoServico: any(named: 'tipoServico'),
          data: any(named: 'data'),
          quantidade: any(named: 'quantidade'),
          valorHora: any(named: 'valorHora'),
          tipoPlantao: any(named: 'tipoPlantao'),
          origemPlantao: any(named: 'origemPlantao'),
          percentualDesconto: any(named: 'percentualDesconto'),
          observacoes: any(named: 'observacoes'),
          confirmarSemelhante: false,
        ),
      ).called(1);
    });

    testWidgets('Cadastrar mesmo assim: reenvia com confirmação e fecha', (
      tester,
    ) async {
      stubRegistrar(
        fn: (confirmar) async => confirmar
            ? const PlantaoRegistrado()
            : PlantaoSemelhanteEncontrado([existente]),
      );

      await salvar(tester);
      await tester.tap(find.text('Cadastrar mesmo assim'));
      await tester.pumpAndSettle();

      verify(
        () => mockRegistrarPlantao(
          tipoServico: any(named: 'tipoServico'),
          data: any(named: 'data'),
          quantidade: any(named: 'quantidade'),
          valorHora: any(named: 'valorHora'),
          tipoPlantao: any(named: 'tipoPlantao'),
          origemPlantao: any(named: 'origemPlantao'),
          percentualDesconto: any(named: 'percentualDesconto'),
          observacoes: any(named: 'observacoes'),
          confirmarSemelhante: true,
        ),
      ).called(1);
      // O sheet fechou (o pop remove a única rota do teste).
      expect(find.text('Salvar Plantão'), findsNothing);
    });

    testWidgets('erro: mostra snackbar e não abre modal', (tester) async {
      stubRegistrar(fn: (_) => Future.error(Exception('falha de rede')));

      await salvar(tester);

      expect(find.text('Plantão parecido já cadastrado'), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });
}
