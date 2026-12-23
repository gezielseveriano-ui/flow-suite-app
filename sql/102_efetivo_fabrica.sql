-- ============================================================================
-- EFETIVO DA FÁBRICA — controle diário de quem está ou não na empresa.
-- Replica a planilha "EFETIVO - OCUPAÇÃO FÁBRICA MDE": seções (1.1 Chefia Caldeiraria ... 2.5 PCP), cada uma com
-- as posições (função + pessoa), e por dia a situação de cada pessoa (presente, ausente, férias, afastamento,
-- em obra), o pedido/produto em que está alocada e observações. Os totais (previsto, presente, MOD, MOI)
-- são calculados na tela.
--
--   efetivo_secoes   : as seções da planilha (1.1, 1.2 ... 2.5)
--   efetivo_posicoes : as linhas fixas de cada seção. tipo 'pessoa' (tem colaborador), 'vaga' (posição prevista
--                      ainda sem ocupante: "FALTA MANTENEDOR") ou 'maquina' (linha só com o nome da máquina)
--   efetivo_dia      : a situação de cada posição em cada dia
--   efetivo_extras   : números soltos do dia (montagem externa, financeiro, DP, serviços gerais, compras)
--
-- Rodar manualmente no SQL Editor do Supabase. Não altera nenhum dado existente.
-- ============================================================================

create table if not exists public.efetivo_secoes (
  id      bigint generated always as identity primary key,
  codigo  text not null unique,                       -- '1.1', '1.6.2', '2.4'
  nome    text not null,
  grupo   text not null check (grupo in ('MOD', 'MOI')),   -- mão de obra direta / indireta
  bloco   text,                                       -- subtotal: 'CALDEIRARIA' (1.1 a 1.5), 'MRS' (1.6.x)
  ordem   int  not null,
  ativo   boolean not null default true
);

create table if not exists public.efetivo_posicoes (
  id         bigint generated always as identity primary key,
  secao_id   bigint not null references public.efetivo_secoes(id),
  ordem      int not null,
  funcao     text not null,
  tipo       text not null default 'pessoa' check (tipo in ('pessoa', 'vaga', 'maquina')),
  matricula  text references public.colaboradores(matricula) on update cascade,
  ativo      boolean not null default true,
  created_at timestamptz not null default now()
);
create index if not exists idx_efetivo_posicoes_secao on public.efetivo_posicoes (secao_id, ordem);

create table if not exists public.efetivo_dia (
  id             bigint generated always as identity primary key,
  data           date not null,
  posicao_id     bigint not null references public.efetivo_posicoes(id) on delete cascade,
  situacao       text not null default 'presente' check (situacao in ('presente', 'ausente', 'ferias', 'afastamento', 'obra')),
  pedido         text,          -- pedido ou área onde está alocado (P198 SERRA VERDE, MRS, FÁBRICA, EXPEDIÇÃO...)
  produto        text,          -- o que está fazendo (ESTRUTURA, TAMBOR, PINTURA...)
  observacao     text,          -- ex.: "SUBSTITUIR WANDERSON"
  atualizado_por uuid references public.perfis(id) default auth.uid(),
  atualizado_em  timestamptz not null default now(),
  unique (data, posicao_id)
);
create index if not exists idx_efetivo_dia_data on public.efetivo_dia (data);

create table if not exists public.efetivo_extras (
  data   date not null,
  chave  text not null,         -- 'montagem_externa', 'financeiro', 'dp', 'servicos_gerais', 'compras'
  qtd    int  not null default 0,
  primary key (data, chave)
);

alter table public.efetivo_secoes   enable row level security;
alter table public.efetivo_posicoes enable row level security;
alter table public.efetivo_dia      enable row level security;
alter table public.efetivo_extras   enable row level security;

-- ler: qualquer usuário ativo. Estrutura (seções/posições): só admin. Lançamento do dia: admin e produção.
drop policy if exists "efetivo_secoes_select" on public.efetivo_secoes;
create policy "efetivo_secoes_select" on public.efetivo_secoes for select to authenticated using (public.autenticado_ativo());
drop policy if exists "efetivo_secoes_admin" on public.efetivo_secoes;
create policy "efetivo_secoes_admin" on public.efetivo_secoes for all to authenticated
  using (public.meu_perfil() = 'admin') with check (public.meu_perfil() = 'admin');

drop policy if exists "efetivo_posicoes_select" on public.efetivo_posicoes;
create policy "efetivo_posicoes_select" on public.efetivo_posicoes for select to authenticated using (public.autenticado_ativo());
drop policy if exists "efetivo_posicoes_admin" on public.efetivo_posicoes;
create policy "efetivo_posicoes_admin" on public.efetivo_posicoes for all to authenticated
  using (public.meu_perfil() = 'admin') with check (public.meu_perfil() = 'admin');

drop policy if exists "efetivo_dia_select" on public.efetivo_dia;
create policy "efetivo_dia_select" on public.efetivo_dia for select to authenticated using (public.autenticado_ativo());
drop policy if exists "efetivo_dia_escrita" on public.efetivo_dia;
create policy "efetivo_dia_escrita" on public.efetivo_dia for all to authenticated
  using (public.meu_perfil() in ('admin', 'producao')) with check (public.meu_perfil() in ('admin', 'producao'));

drop policy if exists "efetivo_extras_select" on public.efetivo_extras;
create policy "efetivo_extras_select" on public.efetivo_extras for select to authenticated using (public.autenticado_ativo());
drop policy if exists "efetivo_extras_escrita" on public.efetivo_extras;
create policy "efetivo_extras_escrita" on public.efetivo_extras for all to authenticated
  using (public.meu_perfil() in ('admin', 'producao')) with check (public.meu_perfil() in ('admin', 'producao'));

-- desde 2026-10-30 o Supabase não dá mais grant automático em tabela nova
grant select, insert, update, delete on public.efetivo_secoes, public.efetivo_posicoes, public.efetivo_dia, public.efetivo_extras to authenticated;
grant select, insert, update, delete on public.efetivo_secoes, public.efetivo_posicoes, public.efetivo_dia, public.efetivo_extras to service_role;

-- seções da planilha (mesma numeração e ordem)
insert into public.efetivo_secoes (codigo, nome, grupo, bloco, ordem) values
  ('1.1',   'CHEFIA CALDEIRARIA',                              'MOD', 'CALDEIRARIA', 1),
  ('1.2',   'PREPARAÇÃO DE TRABALHO',                          'MOD', 'CALDEIRARIA', 2),
  ('1.3',   'MONTAGEM CALDEIRARIA',                            'MOD', 'CALDEIRARIA', 3),
  ('1.4',   'SOLDA',                                           'MOD', 'CALDEIRARIA', 4),
  ('1.5',   'ACABAMENTO',                                      'MOD', 'CALDEIRARIA', 5),
  ('1.6.1', 'COMPONENTES FERROVIÁRIOS — REFORMA DE TRIÂNGULOS', 'MOD', 'MRS', 6),
  ('1.6.2', 'COMPONENTES FERROVIÁRIOS — REFORMA DE LATERAIS E TRAVESSAS', 'MOD', 'MRS', 7),
  ('1.6.3', 'COMPONENTES FERROVIÁRIOS — REFORMA VLI',          'MOD', 'MRS', 8),
  ('1.6.4', 'COMPONENTES FERROVIÁRIOS — MÃO DE OBRA INDIRETA (MOI)', 'MOD', 'MRS', 9),
  ('1.7',   'SETOR DE USINAGEM',                               'MOD', null, 10),
  ('1.8',   'SETOR FABRICAÇÃO ROLETES',                        'MOD', null, 11),
  ('1.9',   'MONTAGEM / ASSISTÊNCIA TÉCNICA',                  'MOD', null, 12),
  ('1.10',  'JATO E PINTURA',                                  'MOD', null, 13),
  ('2.1',   'LOGÍSTICA',                                       'MOI', null, 14),
  ('2.2',   'MANUTENÇÃO',                                      'MOI', null, 15),
  ('2.3',   'TRANSPORTE',                                      'MOI', null, 16),
  ('2.4',   'GARANTIA DA QUALIDADE',                           'MOI', null, 17),
  ('2.5',   'PCP — PROGRAMAÇÃO E CONTROLE DA PRODUÇÃO',        'MOI', null, 18)
on conflict (codigo) do nothing;
