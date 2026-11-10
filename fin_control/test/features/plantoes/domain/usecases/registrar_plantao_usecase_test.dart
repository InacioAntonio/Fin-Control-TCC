import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/repositories/i_servico_repository.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_plantao_usecase.dart';
import 'package:fin_control/features/plantoes/data/models/servico_model.dart';

class MockServicoRepository extends Mock implements IServicoRepository {}

class FakeServico extends Fake implements Servico {}

void main() {
  late RegistrarPlantaoUseCase useCase;
  late MockServicoRepository mockRepository;

  setUpAll(() {
    registerFallbackValue(FakeServico());
  });

  setUp(() {
    mockRepository = MockServicoRepository();
    useCase = RegistrarPlantaoUseCase(mockRepository);
  });

  const tipoServico = TipoServico(
    id: 'tipo-hosp-1',
    usuarioId: 'user-123',
    nome: 'Hospital Central',
    valorServico: 100.0,
    valorDesconto: 5.0,
  );

  group('RegistrarPlantaoUseCase', () {
    test('deve registrar plantão fixo com valor e origem corretos', () async {
      when(() => mockRepository.registrar(any())).thenAnswer((_) async {});

      final dataPlantao = DateTime(2026, 10, 15);
      await useCase(
        tipoServico: tipoServico,
        data: dataPlantao,
        quantidade: 12.0,
        valorHora: 100.0, // R$ 1.200 total / 12h
        tipoPlantao: TipoPlantao.diurno,
        origemPlantao: OrigemPlantao.fixo,
        percentualDesconto: 5,
        observacoes: 'Escala regular',
      );

      final captured = verify(
        () => mockRepository.registrar(captureAny()),
      ).captured;
      expect(captured.length, 1);
      final servico = captured.first as Servico;

      expect(servico.usuarioId, 'user-123');
      expect(servico.quantidade, 12.0);
      expect(servico.valorHora, 100.0);
      expect(servico.valorBrutoPrevisto, 1200.0);
      expect(servico.origemPlantao, OrigemPlantao.fixo);
      expect(servico.tipoPlantao, TipoPlantao.diurno);
      expect(servico.observacoes, 'Escala regular');
      expect(servico.status, StatusServico.pendente);
    });

    test(
      'deve registrar plantão de cobertura/troca preservando informações',
      () async {
        when(() => mockRepository.registrar(any())).thenAnswer((_) async {});

        final dataPlantao = DateTime(2026, 10, 16);
        await useCase(
          tipoServico: tipoServico,
          data: dataPlantao,
          quantidade: 12.0,
          valorHora: 125.0, // R$ 1.500 total / 12h
          tipoPlantao: TipoPlantao.noturno,
          origemPlantao: OrigemPlantao.troca,
          observacoes: 'Troca/Cobertura com: Dr. João',
        );

        final captured = verify(
          () => mockRepository.registrar(captureAny()),
        ).captured;
        final servico = captured.first as Servico;

        expect(servico.origemPlantao, OrigemPlantao.troca);
        expect(servico.valorHora, 125.0);
        expect(servico.valorBrutoPrevisto, 1500.0);
        expect(servico.observacoes, 'Troca/Cobertura com: Dr. João');
      },
    );

    test('deve serializar e desserializar origem_plantao em ServicoModel', () {
      final servico = Servico(
        id: 'serv-1',
        usuarioId: 'user-123',
        tipo: tipoServico,
        data: DateTime(2026, 10, 15),
        valorHora: 100.0,
        quantidade: 12.0,
        valorRecebidoReal: 0,
        status: StatusServico.pendente,
        origemPlantao: OrigemPlantao.extra,
      );

      final model = ServicoModel(
        id: servico.id,
        usuarioId: servico.usuarioId,
        tipo: servico.tipo,
        data: servico.data,
        valorHora: servico.valorHora,
        quantidade: servico.quantidade,
        valorRecebidoReal: servico.valorRecebidoReal,
        status: servico.status,
        origemPlantao: servico.origemPlantao,
      );

      final json = model.toJson();
      expect(json['origem_plantao'], 'EXTRA');

      final fromJson = ServicoModel.fromJson({
        'id': 'serv-1',
        'usuario_id': 'user-123',
        'tipo': {
          'id': tipoServico.id,
          'usuario_id': tipoServico.usuarioId,
          'nome': tipoServico.nome,
          'valor_servico': tipoServico.valorServico,
          'valor_desconto': tipoServico.valorDesconto,
        },
        'data': DateTime(2026, 10, 15).toIso8601String(),
        'valor_hora': 100.0,
        'quantidade': 12.0,
        'origem_plantao': 'EXTRA',
        'status': 'PENDENTE',
      });

      expect(fromJson.origemPlantao, OrigemPlantao.extra);
      expect(fromJson.origemPlantao?.label, 'Extra / Coringa');
    });
  });
}
