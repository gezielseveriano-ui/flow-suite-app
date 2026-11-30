-- ============================================================================
-- Almoxarifado: ARQUIVAR pedidos já finalizados (tudo recebido) na tela de
-- Pedidos do Almoxarifado, sem mexer no arquivamento do Dashboard/PCP
-- (pedidos.arquivado, sql/069). São duas marcas independentes.
-- ============================================================================

alter table public.pedidos
  add column if not exists arquivado_almox boolean not null default false;

create or replace function public.arquivar_pedido_almox(p_pedido_id bigint, p_arquivado boolean)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if public.meu_perfil() not in ('almoxarifado', 'logistica', 'admin') then
    raise exception 'Sem permissão para arquivar pedido no Almoxarifado';
  end if;

  update public.pedidos set arquivado_almox = p_arquivado where id = p_pedido_id;

  if not found then
    raise exception 'Pedido não encontrado';
  end if;
end;
$$;

grant execute on function public.arquivar_pedido_almox(bigint, boolean) to authenticated;
