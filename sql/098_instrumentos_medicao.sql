-- ============================================================================
-- FactoryView -- Controle de instrumentos de medição (Qualidade).
-- Substitui a planilha MG-007 (A = Controle de Calibração, B = Controle de Verificação).
--
-- tipo 'calibracao'  : instrumento calibrado por laboratório externo. A próxima calibração
--                      é sempre data da calibração + 2 anos (730 dias), calculada na tela.
-- tipo 'verificacao' : instrumento verificado internamente contra um instrumento de referência
--                      calibrado (trena, esquadro, gabarito de solda...).
--
-- Qualidade e Admin lançam e corrigem; os demais perfis só consultam.
-- A carga inicial da planilha é feita à parte (98b_carga_instrumentos.sql, fora do GitHub).
-- ============================================================================

create table public.instrumentos_medicao (
  id                    bigint generated always as identity primary key,
  tipo                  text not null check (tipo in ('calibracao', 'verificacao')),
  codigo                text not null,                 -- MDE-003, MDE CI - 02 ...
  descricao             text not null,                 -- Súbito, Paquímetro Universal, Trena ...
  unidade               text,                          -- mm
  intervalo             text,                          -- 0a300, 50 A 150, 0 a 5000
  setor                 text,                          -- calibração: setor; verificação: localização
  responsavel           text,                          -- quem usa (ou onde fica: ARMARIO CQ)
  limite_aceitacao      text,                          -- texto: há valores como '0,1µm/1µm'
  marca                 text,
  -- calibração
  data_calibracao       date,
  situacao              text check (situacao in ('em_calibracao', 'reprovado', 'descartado')),
  rastreabilidade       text,                          -- padrão usado (CAR.001, PA-BR-01 ...)
  laboratorio           text,
  certificado           text,
  -- verificação
  data_entrega          date,
  instrumento_referencia text,                         -- código do instrumento calibrado usado como referência
  status_verificacao    text,                          -- AP / REP
  observacao            text,
  atualizado_em         timestamptz not null default now(),
  atualizado_por        uuid references public.perfis(id) default auth.uid(),
  criado_em             timestamptz not null default now()
);

create unique index uq_instrumentos_medicao_codigo on public.instrumentos_medicao (tipo, lower(trim(codigo)));

alter table public.instrumentos_medicao enable row level security;

create policy "instrumentos_medicao_select" on public.instrumentos_medicao
  for select to authenticated using (public.autenticado_ativo());
create policy "instrumentos_medicao_insert" on public.instrumentos_medicao
  for insert to authenticated with check (public.meu_perfil() in ('qualidade', 'admin'));
create policy "instrumentos_medicao_update" on public.instrumentos_medicao
  for update to authenticated
  using (public.meu_perfil() in ('qualidade', 'admin'))
  with check (public.meu_perfil() in ('qualidade', 'admin'));
create policy "instrumentos_medicao_delete" on public.instrumentos_medicao
  for delete to authenticated using (public.meu_perfil() in ('qualidade', 'admin'));

-- desde 2026-10-30 o Supabase não dá mais grant automático em tabela nova
grant select, insert, update, delete on public.instrumentos_medicao to authenticated;
grant select, insert, update, delete on public.instrumentos_medicao to service_role;
