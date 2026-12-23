-- ============================================================================
-- Setor do item definido à mão pelo PCP (ex.: chapa/borracha de REVESTIMENTO dentro de um desenho de ESTRUTURA).
--
-- Um desenho vem da Engenharia com UM setor (ex.: ESTRUTURA), mas algumas posições dele podem ser de outro
-- setor (REVESTIMENTO). O PCP passa a poder trocar o setor de cada item. Quando o PCP troca, o item fica
-- marcado com setor_manual = true; assim, ao reler o desenho, o sistema NÃO devolve o item para o setor do
-- desenho. Itens existentes ficam como estão (setor_manual = false).
--
-- Rodar manualmente no SQL Editor do Supabase. Não altera nenhum dado existente.
-- ============================================================================

alter table public.itens
  add column if not exists setor_manual boolean not null default false;

comment on column public.itens.setor_manual is
  'true = o PCP escolheu o setor (produto) deste item à mão; a releitura do desenho não sobrescreve.';
