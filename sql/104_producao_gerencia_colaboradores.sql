-- Perfil "producao" passa a gerenciar as abas Colaboradores, Atividades e Setores/CC do
-- Apontamento de Horas (antes só admin). Inclui definir o PIN do quiosque.
-- Rodar manualmente no SQL Editor do Supabase.

drop policy if exists "colaboradores_admin_all" on public.colaboradores;
drop policy if exists "colaboradores_gerencia" on public.colaboradores;
create policy "colaboradores_gerencia" on public.colaboradores
  for all to authenticated
  using (public.meu_perfil() in ('admin', 'producao'))
  with check (public.meu_perfil() in ('admin', 'producao'));

drop policy if exists "atividades_admin_all" on public.atividades;
drop policy if exists "atividades_gerencia" on public.atividades;
create policy "atividades_gerencia" on public.atividades
  for all to authenticated
  using (public.meu_perfil() in ('admin', 'producao'))
  with check (public.meu_perfil() in ('admin', 'producao'));

drop policy if exists "setores_cc_admin_all" on public.setores_cc;
drop policy if exists "setores_cc_gerencia" on public.setores_cc;
create policy "setores_cc_gerencia" on public.setores_cc
  for all to authenticated
  using (public.meu_perfil() in ('admin', 'producao'))
  with check (public.meu_perfil() in ('admin', 'producao'));

create or replace function public.definir_pin_colaborador(p_matricula text, p_pin text)
returns void
language plpgsql
security definer
set search_path = public, extensions
as $$
begin
  if public.meu_perfil() not in ('admin', 'producao') then
    raise exception 'Sem permissão para definir PIN';
  end if;
  if p_pin is null or length(p_pin) < 4 then
    raise exception 'PIN precisa ter ao menos 4 dígitos';
  end if;

  insert into public.colaboradores_pin (matricula, pin_hash, updated_at)
  values (p_matricula, crypt(p_pin, gen_salt('bf')), now())
  on conflict (matricula) do update set pin_hash = excluded.pin_hash, updated_at = now();
end;
$$;
