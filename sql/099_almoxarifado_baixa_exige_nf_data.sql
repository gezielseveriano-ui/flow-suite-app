-- ============================================================================
-- Almoxarifado: toda baixa (quantidade recebida > 0) exige NF e data de recebimento.
--
-- A tela já bloqueia isso (almoxarifado.html), mas a regra também vale aqui no
-- banco para não depender da tela. Sem NF e sem data de recebimento a gravação
-- é recusada. Quantidade 0 (desfazer a baixa) continua liberada.
--
-- Rodar manualmente no SQL Editor do Supabase.
-- ============================================================================

create or replace function public.editar_recebimento_almoxarifado(
  p_id bigint, p_quantidade_recebida numeric, p_nf text, p_observacao text,
  p_data_recebimento_nf date default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if public.meu_perfil() not in ('almoxarifado', 'logistica', 'admin') then
    raise exception 'Sem permissão para editar recebimento';
  end if;
  if p_quantidade_recebida is null or p_quantidade_recebida < 0 then
    raise exception 'Quantidade recebida inválida';
  end if;
  if p_quantidade_recebida > 0 then
    if nullif(trim(coalesce(p_nf, '')), '') is null then
      raise exception 'Informe a NF para dar baixa no item';
    end if;
    if p_data_recebimento_nf is null then
      raise exception 'Informe a data de recebimento para dar baixa no item';
    end if;
  end if;

  update public.almoxarifado_itens
  set quantidade_recebida = p_quantidade_recebida,
      nf                  = nullif(trim(p_nf), ''),
      observacao          = nullif(trim(p_observacao), ''),
      data_recebimento_nf = p_data_recebimento_nf,
      updated_at          = now()
  where id = p_id;

  if not found then
    raise exception 'Item não encontrado';
  end if;
end;
$$;
