import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/presentation/widgets/plantao_list_item.dart';

void main() {
  final currencyFmt = NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$');

  testWidgets('PlantaoListItem deve exibir o nome do Hospital no subtítulo', (
    tester,
  ) async {
    const tipo = TipoServico(
      id: 't1',
      usuarioId: 'u1',
      nome: 'Plantão UTI',
      local: 'Hospital Santa Clara',
      valorServico: 120.0,
    );

    final servico = Servico(
      id: 's1',
      usuarioId: 'u1',
      tipo: tipo,
      data: DateTime(2026, 9, 20),
      valorHora: 120.0,
      quantidade: 12.0,
      valorRecebidoReal: 0,
      status: StatusServico.pendente,
      tipoPlantao: TipoPlantao.diurno,
      origemPlantao: OrigemPlantao.fixo,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlantaoListItem(
            servico: servico,
            currencyFmt: currencyFmt,
            onTap: () {},
          ),
        ),
      ),
    );

    // Deve exibir o título do serviço
    expect(find.text('Plantão UTI'), findsOneWidget);

    // Deve exibir o Hospital no subtítulo no padrão solicitado
    expect(
      find.text('Hospital Santa Clara • 20/09/2026 • 12h • Diurno • Fixo'),
      findsOneWidget,
    );
  });

  testWidgets(
    'PlantaoListItem sem hospital informado exibe subtítulo sem prefixo de local',
    (tester) async {
      const tipo = TipoServico(
        id: 't2',
        usuarioId: 'u1',
        nome: 'Sobreaviso',
        local: null,
        valorServico: 50.0,
      );

      final servico = Servico(
        id: 's2',
        usuarioId: 'u1',
        tipo: tipo,
        data: DateTime(2026, 9, 21),
        valorHora: 50.0,
        quantidade: 6.0,
        valorRecebidoReal: 0,
        status: StatusServico.pendente,
        tipoPlantao: TipoPlantao.sobreaviso,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PlantaoListItem(
              servico: servico,
              currencyFmt: currencyFmt,
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('Sobreaviso'), findsOneWidget);
      expect(find.text('21/09/2026 • 6h • Sobreaviso'), findsOneWidget);
    },
  );
}
