# Templates de Documentação

| Tipo | Template | Onde salvar | Nomenclatura | Quando usar |
| :-- | :-- | :-- | :-- | :-- |
| **Spec** | [SPEC_TEMPLATE.md](SPEC_TEMPLATE.md) | `docs/specs/` | `<feature>-<nome>.md` | **O quê e por quê**: antes de iniciar uma feature ou mudança relevante de comportamento |
| **Plan** | [PLAN_TEMPLATE.md](PLAN_TEMPLATE.md) | `docs/plans/` | `AAAA-MM-DD-<nome>.md` | **Como**: passo a passo de implementação de uma spec aprovada |
| **ADR** | [ADR_TEMPLATE.md](ADR_TEMPLATE.md) | `docs/adr/` | `NNNN-<titulo-kebab>.md` | **Decisão arquitetural** difícil de reverter (lib nova, padrão de estado, modelagem de banco) |

## Fluxo

```
Spec (aprovada) ──► ADR(s) se houver decisão estrutural ──► Plan ──► Implementação ──► Spec = "Implementada"
```

## Regras

- ADRs são **imutáveis** após aceitos: para mudar, crie um novo ADR e marque o antigo como `Substituído por ADR-NNNN`.
- Numeração dos ADRs é sequencial (`0001`, `0002`, ...).
- Specs e Plans devem respeitar as Leis do [`AGENTS.md`](../../AGENTS.md).
