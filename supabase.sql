-- Tamasnoopy: Datenbank für Leaderboard, Freunde und Besuche
--
-- So richtest du sie ein:
--   1. Auf supabase.com ein kostenloses Projekt anlegen.
--   2. Links "SQL Editor" öffnen, diese ganze Datei einfügen und "Run" drücken.
--   3. Oben auf "Connect" klicken, dort die Projekt-URL und den "Publishable key" kopieren
--      und in die Datei online.js eintragen.
--
-- Mehrfach ausführen ist erlaubt. Vorhandene Spieler und Punkte bleiben dabei erhalten.
--
-- Wie es geschützt ist: Die Tabellen liegen im Schema "tama", an das von außen niemand herankommt.
-- Das Spiel darf nur die Funktionen "tama_..." ganz unten aufrufen. Jeder Spieler hat einen geheimen
-- Schlüssel auf seinem Gerät, hier liegt davon nur der Fingerabdruck. Ohne den Schlüssel kann
-- niemand etwas im Namen eines anderen ändern.

begin;

create schema if not exists tama;
revoke all on schema tama from public, anon, authenticated;

-- ==================== Tabellen ====================

create table if not exists tama.players (
  id       text primary key check (id ~ '^[0-9a-f]{16}$'),
  secret   bytea not null,                       -- Fingerabdruck des geheimen Schlüssels
  name     text not null,                        -- Benutzername, wie er angezeigt wird
  name_key text not null unique,                 -- derselbe Name klein und ohne Sonderzeichen
  code     text not null unique,                 -- Freundescode, sechs Zeichen
  dog      text not null default 'Hund',
  home     jsonb not null default '{}'::jsonb,   -- Aussehen von Hund und Zuhause
  level    int  not null default 1,
  golds    int  not null default 0,
  listed   boolean not null default true,        -- im Leaderboard sichtbar
  created  timestamptz not null default now(),
  seen     timestamptz not null default now()
);

create table if not exists tama.games (
  id   text primary key,
  gold int not null,                             -- Punkte für eine Goldmedaille
  cap  int not null,                             -- mehr ist nicht möglich
  low  boolean not null default false            -- weniger ist besser (gespeichert wird 1000 minus Wert)
);

create table if not exists tama.scores (
  player text not null references tama.players(id) on delete cascade,
  game   text not null references tama.games(id) on delete cascade,
  week   int  not null default 0,                -- 0 = für immer, sonst Jahr und Kalenderwoche
  best   int  not null check (best > 0),
  at     timestamptz not null default now(),
  primary key (player, game, week)
);
create index if not exists scores_top on tama.scores (game, week, best desc);

create table if not exists tama.friends (
  a      text not null references tama.players(id) on delete cascade,
  b      text not null references tama.players(id) on delete cascade,
  asker  text not null,                          -- wer gefragt hat
  ok     boolean not null default false,         -- angenommen?
  at     timestamptz not null default now(),
  primary key (a, b),
  check (a < b)
);
create index if not exists friends_b on tama.friends (b);

create table if not exists tama.blocks (
  who  text not null references tama.players(id) on delete cascade,
  whom text not null references tama.players(id) on delete cascade,
  at   timestamptz not null default now(),
  primary key (who, whom)
);

create table if not exists tama.reports (        -- hier siehst du gemeldete Spieler
  id   bigint generated always as identity primary key,
  who  text not null,
  whom text not null,
  name text not null,
  at   timestamptz not null default now()
);

create table if not exists tama.post (           -- Briefkasten: Besuche, Päckchen, Grüße
  id   bigint generated always as identity primary key,
  dest text not null references tama.players(id) on delete cascade,
  src  text not null references tama.players(id) on delete cascade,
  kind text not null,
  data jsonb not null default '{}'::jsonb,
  at   timestamptz not null default now()
);
create index if not exists post_dest on tama.post (dest, id);

create table if not exists tama.parcels (        -- ein Päckchen pro Freund und Tag
  src  text not null references tama.players(id) on delete cascade,
  dest text not null references tama.players(id) on delete cascade,
  day  date not null,
  primary key (src, dest, day)
);

create table if not exists tama.limits (         -- bremst, wer zu schnell zu viel will
  who  text not null,
  what text not null,
  slot bigint not null,
  n    int not null default 1,
  until timestamptz not null default now(),
  primary key (who, what, slot)
);

create table if not exists tama.moves (          -- Umzug auf ein anderes Gerät, 15 Minuten gültig
  code  text primary key,
  data  text not null,
  until timestamptz not null default now() + interval '15 minutes'
);

create table if not exists tama.words (word text primary key);  -- in Benutzernamen verboten

alter table tama.players enable row level security;
alter table tama.games   enable row level security;
alter table tama.scores  enable row level security;
alter table tama.friends enable row level security;
alter table tama.blocks  enable row level security;
alter table tama.reports enable row level security;
alter table tama.post    enable row level security;
alter table tama.parcels enable row level security;
alter table tama.limits  enable row level security;
alter table tama.words   enable row level security;
alter table tama.moves   enable row level security;
revoke all on all tables in schema tama from public, anon, authenticated;

insert into tama.words values
  ('admin'), ('moderator'), ('tamasnoopy'), ('hitler'), ('nazi'), ('fick'), ('fotze'), ('hure'), ('nutte'),
  ('arsch'), ('wichs'), ('penis'), ('porn'), ('fuck'), ('shit'), ('bitch'), ('cunt'), ('rape'), ('sex')
on conflict do nothing;

insert into tama.games (id, gold, cap, low) values
  ('hill', 800, 20000, false),
  ('fly', 40, 2000, false),
  ('slice', 80, 2000, false),
  ('lily', 80, 5000, false),
  ('goal', 22, 1000, false),
  ('tower', 40, 2000, false),
  ('puzzle', 900, 50000, false),
  ('merge', 8000, 4000000, false),
  ('melody', 14, 500, false),
  ('ttt', 9, 1000, false),
  ('tug', 22, 60, false),
  ('sky', 300, 20000, false),
  ('bones', 38, 300, false),
  ('walk', 60, 300, false),
  ('cups', 10, 200, false),
  ('memo', 8, 994, true),
  ('sled', 2600, 100000, false),
  ('hop', 110, 5000, false),
  ('bubble', 4800, 200000, false),
  ('brick', 5000, 200000, false),
  ('snake', 60, 2000, false),
  ('mole', 85, 1000, false),
  ('hoop', 45, 2000, false),
  ('golf', 25, 991, true),
  ('hockey', 20, 500, false),
  ('fish', 380, 5000, false),
  ('fruit', 2600, 60000, false),
  ('beat', 28000, 200000, false),
  ('four', 5, 500, false),
  ('block', 1800, 200000, false),
  ('sort', 30, 5000, false),
  ('pipe', 30, 5000, false),
  ('mine', 320, 20000, false),
  ('word', 30, 5000, false),
  ('sudoku', 15, 5000, false),
  ('odd', 35, 1000, false),
  ('maze', 10, 500, false),
  ('gesamt', 1, 100000, false)
on conflict (id) do update set gold = excluded.gold, cap = excluded.cap, low = excluded.low;

-- ==================== Werkzeuge ====================

create or replace function tama.week() returns int language sql stable set search_path = '' as
$$ select to_char(now() at time zone 'Europe/Berlin', 'IYYYIW')::int $$;

create or replace function tama.name_key(p text) returns text language sql immutable set search_path = '' as
$$ select regexp_replace(lower(p), '[^[:alnum:]]', '', 'g') $$;

-- true, solange "who" bei "what" in diesem Zeitfenster unter der Grenze bleibt
create or replace function tama.allow(p_who text, p_what text, p_max int, p_seconds int) returns boolean
language plpgsql security definer set search_path = '' as $$
declare k int;
begin
  if p_who is null then return true; end if;
  insert into tama.limits (who, what, slot, until) values (p_who, p_what, floor(extract(epoch from now()) / p_seconds)::bigint, now() + make_interval(secs => p_seconds))
  on conflict (who, what, slot) do update set n = tama.limits.n + 1 returning n into k;
  return k <= p_max;
end $$;

-- Fingerabdruck der Internetadresse, ändert sich jeden Tag und wird danach gelöscht
create or replace function tama.visitor() returns text language plpgsql stable set search_path = '' as $$
declare h json; ip text;
begin
  h := nullif(current_setting('request.headers', true), '')::json;
  ip := nullif(btrim(split_part(h ->> 'x-forwarded-for', ',', 1)), '');
  return 'ip:' || left(encode(sha256(convert_to(ip || current_date::text, 'UTF8')), 'hex'), 24);
exception when others then return null;
end $$;

create or replace function tama.knows(p_id text, p_key text) returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from tama.players where id = p_id and secret = sha256(convert_to(p_key, 'UTF8'))) $$;

create or replace function tama.name_problem(p_id text, p_name text) returns text language plpgsql stable security definer set search_path = '' as $$
declare k text := tama.name_key(p_name); plain text := translate(k, '0134578', 'oieastb');
begin
  if char_length(p_name) not between 2 and 14 or char_length(k) < 2 or p_name !~ '^[[:alnum:]][[:alnum:] _.-]*$' then return 'name_bad'; end if;
  if exists (select 1 from tama.words where strpos(k, word) > 0 or strpos(plain, word) > 0) then return 'name_bad'; end if;
  if exists (select 1 from tama.players where name_key = k and id <> p_id) then return 'name_taken'; end if;
  return null;
end $$;

create or replace function tama.are_friends(p_x text, p_y text) returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from tama.friends where a = least(p_x, p_y) and b = greatest(p_x, p_y) and ok) $$;

create or replace function tama.is_blocked(p_x text, p_y text) returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from tama.blocks where (who = p_x and whom = p_y) or (who = p_y and whom = p_x)) $$;

-- Was andere von einem Spieler sehen
create or replace function tama.card(p tama.players) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('id', p.id, 'n', p.name, 'd', p.dog, 'l', p.level, 'g', p.golds,
    'ago', floor(extract(epoch from now() - p.seen))::int,
    'look', jsonb_build_object('hair', p.home -> 'hair', 'wear', p.home -> 'wear', 'age', p.home -> 'age'))
$$;

-- Freunde, Anfragen und Post eines Spielers
create or replace function tama.state(p_id text) returns jsonb language sql stable security definer set search_path = '' as $$
  with pairs as (
    select case when f.a = p_id then f.b else f.a end as other, f.ok, f.asker = p_id as mine, f.at
    from tama.friends f where f.a = p_id or f.b = p_id
  )
  select jsonb_build_object(
    'ok', true, 'code', me.code, 'name', me.name, 'week', tama.week(),
    'friends', coalesce((select jsonb_agg(tama.card(p) || jsonb_build_object('gift', exists (
        select 1 from tama.parcels q where q.src = p_id and q.dest = p.id and q.day = (now() at time zone 'Europe/Berlin')::date))
        order by p.seen desc) from pairs x join tama.players p on p.id = x.other where x.ok), '[]'::jsonb),
    'asks', coalesce((select jsonb_agg(tama.card(p) order by x.at desc) from pairs x join tama.players p on p.id = x.other where not x.ok and not x.mine), '[]'::jsonb),
    'sent', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'n', p.name, 'd', p.dog) order by x.at desc) from pairs x join tama.players p on p.id = x.other where not x.ok and x.mine), '[]'::jsonb),
    'post', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'from', m.src, 'n', p.name, 'd', p.dog, 'k', m.kind, 'x', m.data,
        'ago', floor(extract(epoch from now() - m.at))::int) order by m.id) from tama.post m join tama.players p on p.id = m.src where m.dest = p_id), '[]'::jsonb))
  from tama.players me where me.id = p_id
$$;

-- Gesamtwertung: Gold gibt 100 Punkte, mehr geht bis 300
create or replace function tama.sum_up(p_id text, p_week int) returns void language plpgsql security definer set search_path = '' as $$
declare s int;
begin
  select sum(round(100 * least(3, case when g.low then g.gold::numeric / greatest(1, 1000 - x.best) else x.best::numeric / g.gold end)))
    into s from tama.scores x join tama.games g on g.id = x.game where x.player = p_id and x.week = p_week and x.game <> 'gesamt';
  if coalesce(s, 0) > 0 then
    insert into tama.scores (player, game, week, best) values (p_id, 'gesamt', p_week, s)
    on conflict (player, game, week) do update set best = excluded.best, at = case when tama.scores.best <> excluded.best then now() else tama.scores.at end;
  end if;
end $$;

create or replace function tama.tidy() returns void language plpgsql security definer set search_path = '' as $$
begin
  delete from tama.limits where until < now();
  delete from tama.moves where until < now();
  delete from tama.post where at < now() - interval '60 days';
  delete from tama.parcels where day < current_date - 3;
  delete from tama.scores where week > 0 and at < now() - interval '30 days';
  delete from tama.friends where not ok and at < now() - interval '60 days';
end $$;

-- ==================== Das darf das Spiel aufrufen ====================

-- Anmelden, Aussehen melden, Neuigkeiten holen
create or replace function public.tama_hello(p_id text, p_key text, p_name text, p_dog text default null, p_home jsonb default null,
  p_level int default null, p_golds int default null, p_listed boolean default null, p_ack bigint default 0)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare me tama.players; bad text; c text; v_name text := btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
  abc constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
begin
  if p_id is null or p_key is null or p_id !~ '^[0-9a-f]{16}$' or p_key !~ '^[0-9a-f]{32}$' then return '{"error":"bad"}'; end if;
  if p_home is not null and (jsonb_typeof(p_home) <> 'object' or length(p_home::text) > 5000) then return '{"error":"bad"}'; end if;
  select * into me from tama.players where id = p_id;
  if me.id is null then
    bad := tama.name_problem(p_id, v_name); if bad is not null then return jsonb_build_object('error', bad); end if;
    if not tama.allow(tama.visitor(), 'neu', 40, 86400) then return '{"error":"slow"}'; end if;
    loop
      select string_agg(substr(abc, 1 + floor(random() * 32)::int, 1), '') into c from generate_series(1, 6);
      exit when not exists (select 1 from tama.players where code = c);
    end loop;
    begin
      insert into tama.players (id, secret, name, name_key, code) values (p_id, sha256(convert_to(p_key, 'UTF8')), v_name, tama.name_key(v_name), c);
    exception when unique_violation then return '{"error":"name_taken"}';
    end;
  else
    if me.secret <> sha256(convert_to(p_key, 'UTF8')) then return '{"error":"key"}'; end if;
    if not tama.allow(p_id, 'hallo', 600, 3600) then return '{"error":"slow"}'; end if;
    if v_name <> '' and v_name <> me.name then
      bad := tama.name_problem(p_id, v_name); if bad is not null then return jsonb_build_object('error', bad); end if;
      if not tama.allow(p_id, 'name', 10, 3600) then return '{"error":"slow"}'; end if;
      update tama.players set name = v_name, name_key = tama.name_key(v_name) where id = p_id;
    end if;
  end if;
  update tama.players set seen = now(),
    dog = coalesce(nullif(left(btrim(regexp_replace(p_dog, '[[:cntrl:]<>]', '', 'g')), 14), ''), dog),
    home = coalesce(p_home, home), level = least(999, greatest(1, coalesce(p_level, level))),
    golds = least(99, greatest(0, coalesce(p_golds, golds))), listed = coalesce(p_listed, listed) where id = p_id;
  if coalesce(p_ack, 0) > 0 then delete from tama.post where dest = p_id and id <= p_ack; end if;
  if random() < 0.01 then perform tama.tidy(); end if;
  return tama.state(p_id);
end $$;

-- Rekorde melden: {"spiel": [bester Wert, bester Wert dieser Woche], ...}
create or replace function public.tama_scores(p_id text, p_key text, p_scores jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare g record; v int; w int; wk int := tama.week(); hit boolean := false;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if jsonb_typeof(p_scores) is distinct from 'object' or length(p_scores::text) > 5000 then return '{"error":"bad"}'; end if;
  if not tama.allow(p_id, 'punkte', 400, 3600) then return '{"error":"slow"}'; end if;
  for g in select t.* from tama.games t where t.id <> 'gesamt' and p_scores ? t.id loop
    begin v := (p_scores -> g.id ->> 0)::int; w := (p_scores -> g.id ->> 1)::int; exception when others then continue; end;
    if v between 1 and g.cap then hit := true;
      insert into tama.scores (player, game, week, best) values (p_id, g.id, 0, v)
      on conflict (player, game, week) do update set best = excluded.best, at = now() where tama.scores.best < excluded.best;
    end if;
    if w between 1 and g.cap then hit := true;
      insert into tama.scores (player, game, week, best) values (p_id, g.id, wk, w)
      on conflict (player, game, week) do update set best = excluded.best, at = now() where tama.scores.best < excluded.best;
    end if;
  end loop;
  if hit then perform tama.sum_up(p_id, 0); perform tama.sum_up(p_id, wk); end if;
  return '{"ok":true}';
end $$;

-- Leaderboard: p_scope ist "alle", "woche" oder "freunde"
create or replace function public.tama_board(p_id text, p_key text, p_game text, p_scope text default 'alle') returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare wk int := case when p_scope = 'woche' then tama.week() else 0 end; r jsonb; mine int; place int;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  select coalesce(jsonb_agg(t.x order by t.best desc, t.at), '[]'::jsonb) into r from (
    select s.best, s.at, jsonb_build_object('id', p.id, 'n', p.name, 'd', p.dog, 's', s.best,
      'look', jsonb_build_object('hair', p.home -> 'hair', 'wear', p.home -> 'wear')) as x
    from tama.scores s join tama.players p on p.id = s.player
    where s.game = p_game and s.week = wk and (p.listed or p.id = p_id) and not tama.is_blocked(p_id, p.id)
      and (p_scope <> 'freunde' or p.id = p_id or tama.are_friends(p_id, p.id))
    order by s.best desc, s.at limit 50) t;
  select s.best into mine from tama.scores s where s.player = p_id and s.game = p_game and s.week = wk;
  if mine is not null then
    select 1 + count(*) into place from tama.scores s join tama.players p on p.id = s.player
    where s.game = p_game and s.week = wk and s.best > mine and p.listed and (p_scope <> 'freunde' or tama.are_friends(p_id, p.id));
  end if;
  return jsonb_build_object('ok', true, 'rows', r, 'mine', mine, 'place', place);
end $$;

-- Wer steckt hinter einem Freundescode?
create or replace function public.tama_find(p_id text, p_key text, p_who text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p tama.players; c text := upper(regexp_replace(coalesce(p_who, ''), '[^A-Za-z0-9]', '', 'g'));
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if not tama.allow(p_id, 'suche', 60, 3600) then return '{"error":"slow"}'; end if;
  select * into p from tama.players where code = c;
  if p.id is null then select * into p from tama.players where name_key = tama.name_key(coalesce(p_who, '')); end if;
  if p.id is null or (p.id <> p_id and tama.is_blocked(p_id, p.id)) then return '{"error":"nobody"}'; end if;
  return jsonb_build_object('ok', true, 'who', tama.card(p), 'self', p.id = p_id, 'friend', tama.are_friends(p_id, p.id));
end $$;

-- Freundschaft anfragen. Hat der andere schon gefragt, seid ihr sofort befreundet.
create or replace function public.tama_ask(p_id text, p_key text, p_to text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare f tama.friends;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if p_to = p_id then return '{"error":"self"}'; end if;
  if not exists (select 1 from tama.players where id = p_to) or tama.is_blocked(p_id, p_to) then return '{"error":"nobody"}'; end if;
  select * into f from tama.friends where a = least(p_id, p_to) and b = greatest(p_id, p_to);
  if f.ok then return tama.state(p_id) || '{"did":"already"}'; end if;
  if f.a is not null and f.asker = p_id then return tama.state(p_id) || '{"did":"sent"}'; end if;
  if (select count(*) from tama.friends where a = p_id or b = p_id) >= 100 then return '{"error":"full"}'; end if;
  if (select count(*) from tama.friends where a = p_to or b = p_to) >= 150 then return '{"error":"full"}'; end if;
  if f.a is not null then
    update tama.friends set ok = true, at = now() where a = f.a and b = f.b;
    insert into tama.post (dest, src, kind) values (p_to, p_id, 'friend');
    return tama.state(p_id) || '{"did":"friends"}';
  end if;
  if not tama.allow(p_id, 'anfrage', 30, 3600) then return '{"error":"slow"}'; end if;
  insert into tama.friends (a, b, asker) values (least(p_id, p_to), greatest(p_id, p_to), p_id) on conflict do nothing;
  return tama.state(p_id) || '{"did":"sent"}';
end $$;

-- Anfrage annehmen oder ablehnen
create or replace function public.tama_answer(p_id text, p_key text, p_from text, p_yes boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if p_yes then
    update tama.friends set ok = true, at = now() where a = least(p_id, p_from) and b = greatest(p_id, p_from) and not ok and asker = p_from;
    if found then insert into tama.post (dest, src, kind) values (p_from, p_id, 'friend'); end if;
  else
    delete from tama.friends where a = least(p_id, p_from) and b = greatest(p_id, p_from) and not ok;
  end if;
  return tama.state(p_id);
end $$;

-- Freund entfernen, auf Wunsch auch blockieren und melden
create or replace function public.tama_part(p_id text, p_key text, p_other text, p_block boolean default false, p_report boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  delete from tama.friends where a = least(p_id, p_other) and b = greatest(p_id, p_other);
  delete from tama.post where dest = p_id and src = p_other;
  if p_block and p_other <> p_id and exists (select 1 from tama.players where id = p_other) then
    insert into tama.blocks (who, whom) values (p_id, p_other) on conflict do nothing;
    if p_report and tama.allow(p_id, 'melden', 10, 86400) then insert into tama.reports (who, whom, name) select p_id, id, name from tama.players where id = p_other; end if;
  end if;
  return tama.state(p_id);
end $$;

-- Zuhause eines anderen Spielers ansehen
create or replace function public.tama_home(p_id text, p_key text, p_other text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p tama.players;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if not tama.allow(p_id, 'besuch', 200, 3600) then return '{"error":"slow"}'; end if;
  select * into p from tama.players where id = p_other;
  if p.id is null or tama.is_blocked(p_id, p_other) then return '{"error":"nobody"}'; end if;
  return jsonb_build_object('ok', true, 'who', tama.card(p) || jsonb_build_object('home', p.home), 'friend', tama.are_friends(p_id, p_other));
end $$;

-- Etwas in den Briefkasten eines Freundes legen: "visit", "parcel" oder "wave"
create or replace function public.tama_send(p_id text, p_key text, p_to text, p_kind text, p_gift text default null, p_word int default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if p_kind is null or p_kind not in ('visit', 'parcel', 'wave') or (p_gift is not null and p_gift !~ '^[a-z]{1,16}$') then return '{"error":"bad"}'; end if;
  if not tama.are_friends(p_id, p_to) then return '{"error":"nobody"}'; end if;
  if p_kind = 'parcel' then
    insert into tama.parcels (src, dest, day) values (p_id, p_to, (now() at time zone 'Europe/Berlin')::date) on conflict do nothing;
    if not found then return '{"error":"today"}'; end if;
  elsif not tama.allow(p_id, p_kind || p_to, 12, 3600) then return '{"error":"slow"}';
  end if;
  insert into tama.post (dest, src, kind, data) values (p_to, p_id, p_kind,
    jsonb_strip_nulls(jsonb_build_object('g', p_gift, 'w', case when p_word between 0 and 30 then p_word end)));
  delete from tama.post where dest = p_to and id not in (select id from tama.post where dest = p_to order by id desc limit 40);
  return '{"ok":true}';
end $$;

-- Alles löschen, was über diesen Spieler gespeichert ist
create or replace function public.tama_leave(p_id text, p_key text) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  delete from tama.players where id = p_id;
  delete from tama.limits where who = p_id;
  return '{"ok":true}';
end $$;

-- Spielstand für den Umzug auf ein anderes Gerät ablegen und genau einmal abholen
create or replace function public.tama_pack(p_id text, p_key text, p_data text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare c text; abc constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if p_data is null or length(p_data) > 60000 then return '{"error":"bad"}'; end if;
  if not tama.allow(p_id, 'umzug', 10, 3600) then return '{"error":"slow"}'; end if;
  delete from tama.moves where until < now();
  select string_agg(substr(abc, 1 + (get_byte(sha256(convert_to(gen_random_uuid()::text, 'UTF8')), 0) % 32), 1), '') into c from generate_series(1, 8) i where i > 0;
  insert into tama.moves (code, data) values (c, p_data);
  return jsonb_build_object('ok', true, 'code', c);
end $$;

create or replace function public.tama_unpack(p_code text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare d text;
begin
  if not tama.allow(coalesce(tama.visitor(), 'alle'), 'abholen', 60, 3600) then return '{"error":"slow"}'; end if;
  delete from tama.moves where code = upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g')) and until > now() returning data into d;
  if d is null then return '{"error":"nobody"}'; end if;
  return jsonb_build_object('ok', true, 'data', d);
end $$;

-- ==================== Rechte ====================

revoke execute on all functions in schema tama from public, anon, authenticated;
do $$
declare f regprocedure;
begin
  for f in select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname like 'tama\_%' loop
    execute format('revoke execute on function %s from public', f);
    execute format('grant execute on function %s to anon, authenticated', f);
  end loop;
end $$;

commit;

notify pgrst, 'reload schema';

select 'Fertig. Jetzt noch die Projekt-URL und den Schlüssel in online.js eintragen.' as tamasnoopy;
