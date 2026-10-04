import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/features/plantoes/domain/entities/servico.dart';
import 'package:fin_control/features/plantoes/domain/entities/tipo_servico.dart';
import 'package:fin_control/features/plantoes/domain/usecases/calcular_status_recebimento_usecase.dart';
import 'package:fin_control/features/plantoes/domain/usecases/registrar_recebimento_usecase.dart';

void main() {
  late RegistrarRecebimentoUseCase usecase;
  late TipoServico tipoPlantao;

  setUp(() {
    usecase = const RegistrarRecebimentoUseCase(
      CalcularStatusRecebimentoUseCase(),
    );
    tipoPlantao = const TipoServico(
      id: '1',
      usuarioId: '1',
      nome: 'Plantão Noturno',
      valorServico: 150.0,
    );
  });

  test(
    'Deve retornar status PAGO se valor recebido igual ao valor esperado',
    () {
      final servico = Servico(
        id: '1',
        usuarioId: 'user1',
        data: DateTime.now(),
        tipo: tipoPlantao,
        valorHora: 100,
        quantidade: 12, // Esperado: 1200
        valorRecebidoReal: 0,
        status: StatusServico.pendente,
      );

      final resultado = usecase.call(servico, 1200);

      expect(resultado.status, StatusServico.pago);
      expect(resultado.valorRecebidoReal, 1200);
    },
  );

  test(
    'Deve retornar status DIVERGENTE se valor recebido for diferente do esperado',
    () {
      final servico = Servico(
        id: '1',
        usuarioId: 'user1',
        data: DateTime.now(),
        tipo: tipoPlantao,
        valorHora: 100,
        quantidade: 12, // Esperado: 1200
        valorRecebidoReal: 0,
        status: StatusServico.pendente,
      );

      final resultado = usecase.call(servico, 1000);

      expect(resultado.status, StatusServico.pagoParcial);
      expect(resultado.valorRecebidoReal, 1000);
    },
  );
}
