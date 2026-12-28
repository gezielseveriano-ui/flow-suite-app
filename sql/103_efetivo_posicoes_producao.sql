-- Efetivo: o perfil "producao" também pode editar as posições (trocar pessoa, criar/remover vaga).
-- Antes só o admin mexia em efetivo_posicoes. Seções continuam só do admin.
-- Rodar manualmente no SQL Editor do Supabase.

drop policy if exists "efetivo_posicoes_admin" on public.efetivo_posicoes;
drop policy if exists "efetivo_posicoes_escrita" on public.efetivo_posicoes;
create policy "efetivo_posicoes_escrita" on public.efetivo_posicoes for all to authenticated
  using (public.meu_perfil() in ('admin', 'producao'))
  with check (public.meu_perfil() in ('admin', 'producao'));
