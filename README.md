# FinControl: aplicativo multiplataforma para gestão financeira de plantonistas

Repositório técnico do Trabalho de Conclusão de Curso (TCC) do Curso Superior de Tecnologia em **Análise e Desenvolvimento de Sistemas** da UFRN (Escola Agrícola de Jundiaí).

Este repositório contém apenas os artefatos técnicos do projeto: código-fonte, testes automatizados, migrations do banco de dados, registros de decisão de arquitetura e instruções de instalação e execução. O texto monográfico do TCC ficará disponível no Repositório Institucional da UFRN após a defesa.

---

# Identificação do Projeto

Aluno: Inácio Antônio de Souza Garcia

E-mail: inacio.garcia.087@ufrn.edu.br

Orientadora: Profa. Dra. Carla Fernandes Curvelo

Semestre/Ano: 2026.2

Descrição do Projeto:

* **Problema abordado:** profissionais de saúde que trabalham em regime de plantão recebem por hora ou por escala, de vários hospitais, com retenções de impostos, atrasos e glosas. Os aplicativos de finanças pessoais pensados para salário fixo não acompanham essa renda variável, e a conferência entre o valor devido e o valor pago costuma ser feita em planilhas.
* **Solução proposta:** um aplicativo que registra os vínculos de trabalho e os plantões, calcula o valor líquido esperado de cada plantão, recebe os pagamentos parciais e as glosas (reconhecidas ou contestadas) e sinaliza as divergências. Também registra despesas com sugestão automática de categoria, acompanha metas de economia e importa e exporta plantões em planilha.
* **Tipo de sistema:** aplicativo móvel multiplataforma (Flutter), com backend como serviço (Supabase: PostgreSQL, autenticação e Row Level Security).

---

# Tecnologias Utilizadas

Linguagem principal: Dart (SDK ^3.11.5)

Frameworks e bibliotecas:

```
Flutter 3.47.5
supabase_flutter      (banco PostgreSQL, autenticação e storage)
flutter_riverpod      (estado da camada de apresentação)
get_it                (injeção de dependências das camadas de domínio e dados)
flutter_dotenv        (configuração por arquivo .env)
intl                  (datas e moeda em pt-BR)
fl_chart              (gráficos)
excel, file_picker    (importação e exportação de planilhas)
share_plus            (compartilhamento do arquivo exportado)
flutter_local_notifications, image_picker, google_fonts
mocktail, flutter_test (testes automatizados)
```

Ferramentas:

```
Git
Android Studio / SDK do Android
Supabase (projeto na nuvem)
```

---

# Arquitetura

O código segue a Clean Architecture, organizado por funcionalidade. Cada funcionalidade tem três camadas:

* **presentation:** telas e provedores do Riverpod;
* **domain:** entidades, casos de uso e interfaces de repositório, em Dart puro (sem Flutter, Riverpod ou Supabase);
* **data:** modelos e implementações dos repositórios, que se comunicam com o Supabase.

O isolamento dos dados de cada usuário é feito no banco, por políticas de Row Level Security. As decisões de arquitetura estão registradas em [`docs/adr`](docs/adr).

---

# Estrutura do Repositório

```
/docs/adr                      registros de decisão de arquitetura (ADR)
/fin_control                   aplicativo Flutter
  /lib/core                    injeção de dependências, rotas, tema, validação
  /lib/shared                  componentes visuais reutilizados
  /lib/features                uma pasta por funcionalidade:
      auth                     cadastro, login e perfil
      plantoes                 vínculos, plantões, recebimentos, glosas e importação
      despesas                 despesas, categorias e sugestão de categoria
      dashboard                tela inicial
      financeiro_dashboard     resultado do mês e metas de economia
      relatorios               relatórios e exportação em planilha
  /test                        testes unitários e de widget
  /supabase/migrations         scripts SQL do banco de dados
  /assets/templates            planilha modelo para importação de plantões
  /tool                        script que gera a planilha modelo
  /android                     projeto Android
```

---

# Requisitos do Sistema

```
Flutter 3.47.5 (canal stable) com Dart 3.11+
Android SDK e um emulador ou celular Android
Uma conta no Supabase (plano gratuito atende)
Git
```

---

# Instalação

Clonar o repositório:

```
git clone https://github.com/InacioAntonio/Fin-Control-TCC.git
cd Fin-Control-TCC/fin_control
```

Instalar as dependências:

```
flutter pub get
```

Configurar o acesso ao Supabase. Copie o modelo e preencha com os dados do seu projeto (Project Settings → API):

Linux/macOS:

```
cp .env.example .env
```

Windows (PowerShell):

```
Copy-Item .env.example .env
```

O aplicativo usa `SUPABASE_URL` e a chave pública (`SUPABASE_ANON_KEY` ou `SUPABASE_PUBLISHABLE_KEY`). Nunca coloque a chave secreta no aplicativo. O arquivo `.env` não é versionado.

Preparar o banco de dados: no SQL Editor do Supabase, execute os scripts de `fin_control/supabase/migrations` em ordem de nome. Observação: as tabelas iniciais (`profiles`, `tipo_servico`, `servico`, `despesa` e `categoria_despesa`) foram criadas pelo painel do Supabase no início do projeto e ainda não estão versionadas como script; as migrations deste repositório partem delas.

---

# Execução do Projeto

Executar o aplicativo em um emulador ou celular conectado:

```
flutter run
```

Gerar o APK de release:

```
flutter build apk --release
```

O arquivo fica em `build/app/outputs/flutter-apk/app-release.apk`.

Executar os testes automatizados:

```
flutter test
```

Executar os testes com cobertura:

```
flutter test --coverage
```

Em máquinas com pouca memória, rodar por pasta e sem paralelismo evita quedas do executor de testes:

```
flutter test -j 1 test/features/plantoes
```

Analisar o código:

```
dart analyze
```

---

# Dados

O projeto não usa dataset externo. Os dados são cadastrados pelo próprio usuário no aplicativo ou importados de uma planilha. A planilha modelo para importação está em `fin_control/assets/templates/modelo_plantoes.xlsx` e também pode ser baixada pela tela de importação.

---

# Deploy

## Execução local

```
cd fin_control
flutter run
```

## Instalação no celular (Android)

Gere o APK com `flutter build apk --release` e instale o arquivo `app-release.apk` no aparelho (é preciso permitir a instalação de fontes desconhecidas).

## Backend

O backend é um projeto no Supabase (serviço gerenciado). Não há servidor próprio para implantar: basta criar o projeto, executar os scripts do banco e configurar o `.env`, como descrito em Instalação.

---

# Reprodutibilidade

Para reproduzir o ambiente:

```
git clone https://github.com/InacioAntonio/Fin-Control-TCC.git
cd Fin-Control-TCC/fin_control
flutter pub get
cp .env.example .env      # preencher com os dados do seu projeto Supabase
flutter test
flutter run
```

Versão descrita no TCC: Flutter 3.47.5, Dart 3.11, 575 testes automatizados aprovados e cobertura de 77,7% das linhas exercitadas (execução de 24/11/2026).
