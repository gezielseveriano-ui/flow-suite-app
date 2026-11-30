-- ============================================================================
-- Almoxarifado: arquivar também pedidos NÃO CADASTRADOS (só existem como
-- número vindo da planilha do Sapiens). Guarda o número num cadastro à parte.
-- Rodar DEPOIS de 095_pedidos_arquivado_almox.sql.
-- ============================================================================

create table if not exists public.almox_pedidos_bruto_arquivados (
  pedido_bruto text primary key,
  arquivado_em timestamptz not null default now(),
  arquivado_por uuid default auth.uid()
);

alter table public.almox_pedidos_bruto_arquivados enable row level security;

drop policy if exists almox_bruto_arq_ler on public.almox_pedidos_bruto_arquivados;
create policy almox_bruto_arq_ler on public.almox_pedidos_bruto_arquivados
  for select to authenticated using (true);

grant select on public.almox_pedidos_bruto_arquivados to authenticated;

create or replace function public.arquivar_bruto_almox(p_bruto text, p_arquivado boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if public.meu_perfil() not in ('almoxarifado', 'logistica', 'admin') then
    raise exception 'Sem permissão para arquivar pedido no Almoxarifado';
  end if;
  if nullif(trim(p_bruto), '') is null then
    raise exception 'Número do pedido vazio';
  end if;
  if p_arquivado then
    insert into public.almox_pedidos_bruto_arquivados (pedido_bruto)
    values (trim(p_bruto)) on conflict (pedido_bruto) do nothing;
  else
    delete from public.almox_pedidos_bruto_arquivados where pedido_bruto = trim(p_bruto);
  end if;
end;
$$;

grant execute on function public.arquivar_bruto_almox(text, boolean) to authenticated;
