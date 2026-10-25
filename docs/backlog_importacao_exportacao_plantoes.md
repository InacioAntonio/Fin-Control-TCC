# Especificação Técnica: Motor de Importação Inteligente e Exportação Contábil de Plantões

> **Status:** Backlog / Planejado para Branch Futura (`feature/importacao-exportacao-plantoes`)  
> **Impacto TCC (UFRN):** Onboarding real para médicos plantonistas vindos de planilhas Excel/Google Sheets, eliminando atrito de cadastro manual de plantões legados.

---

## 1. Formatos de Arquivo e Particularidades (Padrão BR)

| Formato | Uso Principal | Pacotes Recomendados | Cuidados Técnicos Obrigatórios |
| :--- | :--- | :--- | :--- |
| **.xlsx (Excel Nativo)** | Padrão ouro (Importação/Exportação). Múltiplas abas e validação. | `excel` + `file_picker` | Datas podem vir como `DateCellValue` (ISO) ou `IntCellValue` (serial date Excel, ex: 46300). Tratar ambos. |
| **.csv (Valores Separados)** | Interoperabilidade rápida (Google Sheets, Numbers, cooperativas). | `csv` + `share_plus` | Excel BR usa `;` como delimitador e `,` decimal. Obrigatório incluir UTF-8 BOM (`\uFEFF`) para preservar acentuação. |
| **.pdf (Relatório Fechado)** | Exportação para prestação de contas com contador/cooperativas. | `pdf` + `printing` | Agrupamento por Hospital/Local e Status com totalizadores no rodapé. |

---

## 2. Dicionário de Dados e Normalização Canônica

| Coluna Planilha | Chave Interna | Obrigatório | Exemplo Aceito | Regra de Negócio & Normalização |
| :--- | :--- | :---: | :--- | :--- |
| **Data do Plantão \*** | `data_plantao` | Sim | `05/10/2026`, `2026-10-05` | Aceita DD/MM/YYYY, YYYY-MM-DD ou DD-MM-YY. |
| **Mês Competência** | `mes_competencia` | Não | `10/2026`, `2026-10` | Se vazio, deriva de `data_plantao` (`YYYY-MM-01`). |
| **Local / Hospital \*** | `local_hospital` | Sim | `Hospital Walfredo Gurgel` | `trim()` de espaços em branco. |
| **Tipo de Serviço \*** | `tipo_servico` | Sim | `Plantão UTI 12h` | Auto-resolução/upsert: faz match case-insensitive com tipos cadastrados; cria automaticamente se inexistente. |
| **Turno** | `turno` | Não | `Noturno`, `Diurno`, `24h` | Normaliza sinônimos (Noite/SN $\rightarrow$ Noturno, Dia/SD $\rightarrow$ Diurno). |
| **Carga Horária (h)** | `carga_horaria` | Não | `12`, `12h` | Extrai inteiros (`int`). Padrão 12 se vazio. |
| **Valor Previsto (R$) \*** | `valor_previsto` | Sim | `1450,00`, `R$ 1.450,00` | Limpa `R$`, pontuação de milhar e converte vírgula decimal em ponto. |
| **Status \*** | `status` | Sim | `RECEBIDO`, `PENDENTE`, `DIVERGENTE` | Normaliza `PAGO`/`QUITADO` $\rightarrow$ `RECEBIDO`. |
| **Valor Recebido (R$)** | `valor_recebido` | Não | `1620,00` | Se status `RECEBIDO` e vazio, assume previsto. Se menor, marca divergência. |
| **Data Recebimento** | `data_recebimento` | Não | `05/11/2026` | Cria registro de conciliação financeira se preenchido. |
| **Observações** | `observacoes` | Não | `Desconto taxa cooperativa` | Preservado como texto livre. |

---

## 3. Fluxo UX de Importação (3 Etapas)

1. **Atalhos na UI:**
   - *Baixar Planilha Modelo:* Compartilha template `.xlsx` / `.csv` direto dos assets do app.
   - *Importar Planilha:* Seleciona arquivo do dispositivo.
2. **Auto-Mapeamento e Dry-Run (Staging):**
   - Mapeamento flexível por similaridade de cabeçalhos.
   - Tela de pré-visualização: itens válidos, novos tipos a serem criados, linhas com erro ou duplicadas ignoradas.
3. **Confirmação e Batch Insert:**
   - Envio em lote com `supabase.from('servicos').insert(listaMaps)` em uma única requisição.
   - Validação de idempotência por chave natural (`data_plantao + local_hospital + turno + valor_previsto`).

---

## 4. Arquitetura (Respeito às Leis de Governança do Fin-Control)

```text
lib/features/plantoes/ (ou lib/features/importacao_exportacao/)
├── domain/
│   ├── entities/
│   │   ├── plantao_import_row.dart
│   │   └── import_preview_result.dart
│   └── usecases/
│       ├── gerar_template_planilha_usecase.dart
│       ├── analisar_arquivo_plantoes_usecase.dart  # Isolate.run (compute)
│       ├── confirmar_importacao_lote_usecase.dart  # Batch Insert
│       └── exportar_plantoes_usecase.dart
├── data/
│   └── services/
│       ├── planilha_parser_service.dart
│       └── planilha_exporter_service.dart
└── presentation/
    ├── providers/
    │   └── plantoes_io_providers.dart       # AsyncNotifier
    ├── pages/
    │   └── importar_plantoes_page.dart      # ConsumerWidget (Smart Container)
    └── widgets/
        ├── import_summary_card.dart         # StatelessWidget puro
        └── import_row_preview_tile.dart     # StatelessWidget puro
```

- **Performance:** Parsing executado em `Isolate.run(...)` para não bloquear a thread principal da UI.
- **Sincronia:** Chamada a `notificarMutacaoFinanceiraRef(ref)` no encerramento da importação para atualização instantânea dos dashboards e listas.
