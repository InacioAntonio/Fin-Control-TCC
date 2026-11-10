import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Converte qualquer erro (Supabase, rede, domínio) em uma mensagem curta,
/// em português, segura para exibir ao usuário.
///
/// Nunca exibe stacktrace, nome de tabela/constraint ou mensagem crua do banco.
/// O erro original é registrado via [debugPrint] apenas em modo debug.
///
/// Uso:
/// ```dart
/// error: (e, _) => ErrorView(message: mensagemAmigavel(e), ...)
/// ```
String mensagemAmigavel(Object error) {
  if (kDebugMode) debugPrint('[erro] ${error.runtimeType}: $error');

  if (error is AuthException) return _mensagemAuth(error);
  if (error is PostgrestException) return _mensagemPostgrest(error);
  if (error is StorageException) {
    return 'Não foi possível enviar o arquivo. Tente novamente.';
  }
  if (error is TimeoutException) {
    return 'O servidor demorou para responder. Verifique sua conexão e tente novamente.';
  }
  if (_ehErroDeRede(error)) {
    return 'Sem conexão com a internet. Verifique sua rede e tente novamente.';
  }
  if (error is StateError && error.message.contains('não autenticado')) {
    return 'Sua sessão expirou. Faça login novamente.';
  }

  // Exceções do próprio domínio: `throw Exception('mensagem em português')`.
  final texto = error.toString();
  const prefixo = 'Exception: ';
  if (texto.startsWith(prefixo) && texto.length > prefixo.length) {
    return texto.substring(prefixo.length);
  }

  return 'Ocorreu um erro inesperado. Tente novamente.';
}

String _mensagemAuth(AuthException e) {
  final code = e.code ?? '';
  final msg = e.message.toLowerCase();

  if (code == 'invalid_credentials' || msg.contains('invalid login')) {
    return 'E-mail ou senha incorretos.';
  }
  if (code == 'email_not_confirmed' || msg.contains('not confirmed')) {
    return 'Confirme seu e-mail antes de entrar. Verifique sua caixa de entrada.';
  }
  if (code == 'user_already_exists' ||
      code == 'email_exists' ||
      msg.contains('already registered')) {
    return 'Já existe uma conta com este e-mail.';
  }
  if (code == 'weak_password' || msg.contains('password should be')) {
    return 'Senha fraca. Use pelo menos 6 caracteres.';
  }
  if (code.contains('rate_limit') || e.statusCode == '429') {
    return 'Muitas tentativas seguidas. Aguarde alguns minutos.';
  }
  if (code == 'session_expired' || code == 'refresh_token_not_found') {
    return 'Sua sessão expirou. Faça login novamente.';
  }
  return 'Não foi possível autenticar. Tente novamente.';
}

String _mensagemPostgrest(PostgrestException e) {
  switch (e.code) {
    case '23505':
      return 'Já existe um registro com esses dados.';
    case '23503':
      return 'Este item está vinculado a outros registros e não pode ser alterado ou removido.';
    case '23502':
      return 'Há um campo obrigatório sem preenchimento.';
    case '23514':
    case '22P02':
    case '22003':
      return 'Algum valor informado é inválido.';
    case '42501':
      return 'Você não tem permissão para realizar esta ação.';
    case 'PGRST116':
      return 'Registro não encontrado.';
    case 'PGRST301':
    case 'PGRST303':
      return 'Sua sessão expirou. Faça login novamente.';
  }
  return 'Não foi possível concluir a operação no servidor. Tente novamente.';
}

bool _ehErroDeRede(Object error) {
  final texto = error.toString();
  return texto.contains('SocketException') ||
      texto.contains('ClientException') ||
      texto.contains('Failed host lookup') ||
      texto.contains('Connection refused') ||
      texto.contains('Network is unreachable');
}
