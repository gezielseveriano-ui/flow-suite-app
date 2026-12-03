-- ============================================================================
-- FactoryView -- Protocolo de NF: a Qualidade (ex.: Vagner Lucio) também gera
-- protocolo, lança/remove NF e apaga protocolo lançado errado (resolver o
-- retroativo). Antes só almoxarifado, logistica e admin (sql/078 e 079).
-- O update do certificado e o certificados_mp já incluem 'qualidade' (086/087).
-- Rodar no SQL Editor do Supabase.
-- ============================================================================

-- 1) gerar protocolo (mesma função do 078, só com 'qualidade' na checagem)
create or replace function public.criar_protocolo_nf(
  p_cnpj text, p_itens jsonb, p_numero_inicial int default null
)
returns table (id bigint, numero int)
language plpgsql
security definer
set search_path = public
as $$
declare
  v_numero int;
  v_id bigint;
begin
  if public.meu_perfil() not in ('almoxarifado', 'logistica', 'qualidade', 'admin') then
    raise exception 'Sem permissão para gerar protocolo';
  end if;
  if p_itens is null or jsonb_array_length(p_itens) = 0 then
    raise exception 'Nenhuma O.C./NF selecionada';
  end if;

  perform pg_advisory_xact_lock(hashtext('protocolo_nf:' || p_cnpj));
  select max(p.numero) + 1 into v_numero from public.protocolos_nf p where p.cnpj = p_cnpj;
  v_numero := coalesce(v_numero, p_numero_inicial, 1);

  insert into public.protocolos_nf (cnpj, numero) values (p_cnpj, v_numero)
  returning protocolos_nf.id into v_id;

  insert into public.protocolos_nf_itens (protocolo_id, oc, nf, fornecedor, data_nf, pedido, certificado)
  select v_id, nullif(trim(i->>'oc'), ''), trim(i->>'nf'), i->>'fornecedor',
         nullif(i->>'data_nf', '')::date, i->>'pedido', coalesce(nullif(i->>'certificado', ''), 'na')
  from jsonb_array_elements(p_itens) i;

  return query select v_id, v_numero;
end;
$$;

-- 2) lançar e tirar NF de um protocolo; apagar protocolo
drop policy if exists "protocolos_nf_itens_insert_almox" on public.protocolos_nf_itens;
create policy "protocolos_nf_itens_insert_almox" on public.protocolos_nf_itens
  for insert to authenticated
  with check (public.meu_perfil() in ('almoxarifado', 'logistica', 'qualidade', 'admin'));

drop policy if exists "protocolos_nf_itens_delete_almox" on public.protocolos_nf_itens;
create policy "protocolos_nf_itens_delete_almox" on public.protocolos_nf_itens
  for delete to authenticated
  using (public.meu_perfil() in ('almoxarifado', 'logistica', 'qualidade', 'admin'));

drop policy if exists "protocolos_nf_delete_almox" on public.protocolos_nf;
create policy "protocolos_nf_delete_almox" on public.protocolos_nf
  for delete to authenticated
  using (public.meu_perfil() in ('almoxarifado', 'logistica', 'qualidade', 'admin'));
