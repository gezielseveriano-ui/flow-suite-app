-- ============================================================================
-- Certificado de matéria-prima ligado a cada material (linha da O.C./SC).
--
-- Hoje o nº do certificado fica na NF do protocolo (certificados_mp, sql/087) e
-- não dá para saber a qual material ele se refere sem abrir o PDF. Esta tabela
-- liga cada certificado ao item do almoxarifado (almoxarifado_itens) que ele
-- cobre. Um material pode ter vários certificados e um certificado pode cobrir
-- mais de um material (mesma corrida).
--
-- Rodar manualmente no SQL Editor do Supabase.
-- ============================================================================

create table if not exists public.certificados_mp_itens (
  id              bigint generated always as identity primary key,
  certificado_id  bigint not null references public.certificados_mp(id) on delete cascade,
  almox_item_id   bigint not null references public.almoxarifado_itens(id) on delete cascade,
  criado_por      uuid references public.perfis(id) default auth.uid(),
  criado_em       timestamptz not null default now(),
  unique (certificado_id, almox_item_id)
);

create index if not exists idx_cert_mp_itens_item on public.certificados_mp_itens (almox_item_id);

alter table public.certificados_mp_itens enable row level security;

drop policy if exists "certificados_mp_itens_select" on public.certificados_mp_itens;
create policy "certificados_mp_itens_select" on public.certificados_mp_itens
  for select to authenticated using (public.autenticado_ativo());

drop policy if exists "certificados_mp_itens_insert" on public.certificados_mp_itens;
create policy "certificados_mp_itens_insert" on public.certificados_mp_itens
  for insert to authenticated
  with check (public.meu_perfil() in ('almoxarifado', 'logistica', 'qualidade', 'admin'));

drop policy if exists "certificados_mp_itens_update" on public.certificados_mp_itens;
create policy "certificados_mp_itens_update" on public.certificados_mp_itens
  for update to authenticated
  using (public.meu_perfil() in ('almoxarifado', 'logistica', 'qualidade', 'admin'))
  with check (public.meu_perfil() in ('almoxarifado', 'logistica', 'qualidade', 'admin'));

drop policy if exists "certificados_mp_itens_delete" on public.certificados_mp_itens;
create policy "certificados_mp_itens_delete" on public.certificados_mp_itens
  for delete to authenticated
  using (public.meu_perfil() in ('almoxarifado', 'logistica', 'qualidade', 'admin'));

-- desde 2026-10-30 o Supabase não dá mais grant automático em tabela nova
grant select, insert, update, delete on public.certificados_mp_itens to authenticated;
grant select, insert, update, delete on public.certificados_mp_itens to service_role;
