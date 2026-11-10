import 'package:flutter_test/flutter_test.dart';
import 'package:fin_control/core/validation/zod.dart';

void main() {
  group('Zod Validation Engine (z)', () {
    group('z.string()', () {
      test('valida campo obrigatório vazio e preenchido', () {
        final schema = z.string('Nome é obrigatório');

        final emptyRes = schema.safeParse('');
        expect(emptyRes.isSuccess, isFalse);
        expect(emptyRes.error, 'Nome é obrigatório');

        final nullRes = schema.safeParse(null);
        expect(nullRes.isSuccess, isFalse);
        expect(nullRes.error, 'Nome é obrigatório');

        final okRes = schema.safeParse('Dr. Silva');
        expect(okRes.isSuccess, isTrue);
        expect(okRes.data, 'Dr. Silva');
      });

      test('valida min e max de caracteres', () {
        final schema = z
            .string()
            .min(3, 'Mínimo de 3 letras')
            .max(10, 'Máximo de 10 letras');

        expect(schema.safeParse('ab').error, 'Mínimo de 3 letras');
        expect(schema.safeParse('12345678901').error, 'Máximo de 10 letras');
        expect(schema.safeParse('12345').isSuccess, isTrue);
      });

      test('valida e suporta trim() em ZodString', () {
        final schema = z.string().trim().min(3, 'Mínimo 3 caracteres');
        final res = schema.safeParse('  abc  ');
        expect(res.isSuccess, isTrue);
        expect(res.data, 'abc');

        final resEmpty = schema.safeParse('    ');
        expect(resEmpty.isSuccess, isFalse);
      });

      test('valida formato de e-mail', () {
        final schema = z.string().email('E-mail inválido');

        expect(schema.safeParse('emailsemarroba').error, 'E-mail inválido');
        expect(schema.safeParse('medico@hospital').error, 'E-mail inválido');
        expect(schema.safeParse('medico@hospital.com').isSuccess, isTrue);
      });

      test('valida campo opcional', () {
        final schema = z.string().optional();

        expect(schema.safeParse(null).isSuccess, isTrue);
        expect(schema.safeParse('').isSuccess, isTrue);
        expect(schema.safeParse('teste').isSuccess, isTrue);
      });
    });

    group('z.number()', () {
      test('valida número positivo', () {
        final schema = z
            .number('Valor obrigatório')
            .positive('Informe um valor maior que zero');

        expect(schema.safeParse(null).error, 'Valor obrigatório');
        expect(schema.safeParse('').error, 'Valor obrigatório');
        expect(schema.safeParse(0).error, 'Informe um valor maior que zero');
        expect(schema.safeParse(-5).error, 'Informe um valor maior que zero');
        expect(schema.safeParse(1500.50).isSuccess, isTrue);
      });

      test('converte e valida moeda brasileira formatada em String', () {
        final schema = z.number().positive('Informe valor positivo');

        expect(schema.safeParse('R\$ 1.250,50').isSuccess, isTrue);
        expect(schema.safeParse('R\$ 1.250,50').data, 1250.5);
        expect(schema.safeParse('0,00').error, 'Informe valor positivo');
      });

      test('valida range min e max', () {
        final schema = z.number().min(10, 'Mínimo 10').max(100, 'Máximo 100');

        expect(schema.safeParse(5).error, 'Mínimo 10');
        expect(schema.safeParse(150).error, 'Máximo 100');
        expect(schema.safeParse(50).isSuccess, isTrue);
      });
    });

    group('z.required<T>() e z.custom<T>()', () {
      test('valida seleção obrigatória de objeto ou id', () {
        final schema = z.required<String>('Selecione uma opção');

        expect(schema.safeParse(null).error, 'Selecione uma opção');
        expect(schema.safeParse('hospital-123').isSuccess, isTrue);
      });

      test('valida predicado customizado', () {
        final schema = z.custom<int>(
          (val) => val != null && val % 2 == 0,
          'Deve ser par',
        );

        expect(schema.safeParse(3).error, 'Deve ser par');
        expect(schema.safeParse(4).isSuccess, isTrue);
      });
    });

    group('z.object() - Schemas de formulários complexos', () {
      test(
        'valida múltiplos campos com mensagens direcionadas para cada campo',
        () {
          final plantaoSchema = z.object({
            'hospital': z.string('Selecione um hospital'),
            'quantidade': z
                .number('Informe a quantidade de horas')
                .positive('Duração deve ser maior que zero'),
            'valor': z
                .number('Informe o valor')
                .positive('Valor deve ser maior que zero'),
          });

          final resultInvalido = plantaoSchema.safeParse({
            'hospital': '',
            'quantidade': 0,
            'valor': 'R\$ 0,00',
          });

          expect(resultInvalido.isValid, isFalse);
          expect(resultInvalido.hasErrors, isTrue);
          expect(resultInvalido.errorFor('hospital'), 'Selecione um hospital');
          expect(
            resultInvalido.errorFor('quantidade'),
            'Duração deve ser maior que zero',
          );
          expect(
            resultInvalido.errorFor('valor'),
            'Valor deve ser maior que zero',
          );
          expect(resultInvalido.firstErrorMessage, isNotNull);

          final resultValido = plantaoSchema.safeParse({
            'hospital': 'Hospital Samaritano',
            'quantidade': 12,
            'valor': 'R\$ 2.400,00',
          });

          expect(resultValido.isValid, isTrue);
          expect(resultValido.errors, isEmpty);
        },
      );

      test(
        'refine permite validações cruzadas entre múltiplos campos (ex: confirmação de senha)',
        () {
          final registerSchema = z
              .object({
                'senha': z
                    .string('Informe a senha')
                    .min(6, 'Mínimo 6 caracteres'),
                'confirmaSenha': z.string('Confirme sua senha'),
              })
              .refine(
                (data) => data['senha'] == data['confirmaSenha'],
                message: 'As senhas não coincidem',
                path: 'confirmaSenha',
              );

          final resultSenhasDiferentes = registerSchema.safeParse({
            'senha': 'senha123',
            'confirmaSenha': 'senha456',
          });

          expect(resultSenhasDiferentes.isValid, isFalse);
          expect(
            resultSenhasDiferentes.errorFor('confirmaSenha'),
            'As senhas não coincidem',
          );

          final resultSenhasIguais = registerSchema.safeParse({
            'senha': 'senha123',
            'confirmaSenha': 'senha123',
          });

          expect(resultSenhasIguais.isValid, isTrue);
        },
      );
    });
  });
}
