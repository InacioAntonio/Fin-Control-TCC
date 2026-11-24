import 'dart:async';
import 'dart:io';

import 'package:fin_control/core/errors/mensagem_erro.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mensagemAmigavel', () {
    test(
      'PostgrestException de unique violation não vaza detalhes do banco',
      () {
        const e = PostgrestException(
          message:
              'duplicate key value violates unique constraint "servico_pkey"',
          code: '23505',
        );
        final msg = mensagemAmigavel(e);
        expect(msg, 'Já existe um registro com esses dados.');
        expect(msg, isNot(contains('constraint')));
      },
    );

    test('PostgrestException de FK informa vínculo', () {
      const e = PostgrestException(message: 'fk', code: '23503');
      expect(mensagemAmigavel(e), contains('vinculado'));
    });

    test(
      'PostgrestException com código desconhecido usa mensagem genérica',
      () {
        const e = PostgrestException(
          message: 'relation "x" does not exist',
          code: '42P01',
        );
        expect(mensagemAmigavel(e), isNot(contains('relation')));
      },
    );

    test('AuthException de credenciais inválidas', () {
      const e = AuthException(
        'Invalid login credentials',
        code: 'invalid_credentials',
      );
      expect(mensagemAmigavel(e), 'E-mail ou senha incorretos.');
    });

    test('AuthException de e-mail já cadastrado', () {
      const e = AuthException('User already registered');
      expect(mensagemAmigavel(e), 'Já existe uma conta com este e-mail.');
    });

    test('SocketException vira mensagem de conexão', () {
      expect(
        mensagemAmigavel(const SocketException('Failed host lookup')),
        contains('Sem conexão'),
      );
    });

    test('TimeoutException vira mensagem de lentidão', () {
      expect(mensagemAmigavel(TimeoutException('x')), contains('demorou'));
    });

    test('Exception do domínio preserva a mensagem sem o prefixo', () {
      expect(
        mensagemAmigavel(Exception('ID inválido para deletar despesa.')),
        'ID inválido para deletar despesa.',
      );
    });

    test('StateError de usuário não autenticado pede novo login', () {
      expect(
        mensagemAmigavel(StateError('Usuário não autenticado')),
        contains('sessão expirou'),
      );
    });

    test('erro desconhecido usa mensagem genérica, sem stacktrace', () {
      final msg = mensagemAmigavel(
        const FormatException('Unexpected character'),
      );
      expect(msg, 'Ocorreu um erro inesperado. Tente novamente.');
    });
  });
}
