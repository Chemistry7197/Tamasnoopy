-- Tamasnoopy: Datenbank für Leaderboard, Freunde, Chat, Duelle und Besuche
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

-- ==================== Das darf das Spiel aufrufen ====================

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

-- ==================== Version 6: Chat, Duelle, Anwesenheit, Owner ====================

alter table tama.players add column if not exists role text not null default '';        -- 'owner' darf das Owner-Menü benutzen
alter table tama.players add column if not exists chat boolean not null default false;   -- Chat eingeschaltet?
alter table tama.players add column if not exists mute_until timestamptz;                -- darf bis dahin nicht chatten
alter table tama.players add column if not exists lock_until timestamptz;                -- bis dahin von allem mit anderen ausgeschlossen
alter table tama.players add column if not exists bad_key text;                          -- vom Owner geänderter Name, geht nicht noch einmal
alter table tama.reports add column if not exists note jsonb;                            -- die letzten Chatnachrichten zur Meldung
alter table tama.reports add column if not exists done boolean not null default false;

create table if not exists tama.chat (           -- nur zwischen Freunden, nach 14 Tagen gelöscht
  id   bigint generated always as identity primary key,
  src  text not null references tama.players(id) on delete cascade,
  dest text not null references tama.players(id) on delete cascade,
  text text not null check (char_length(text) between 1 and 200),
  seen boolean not null default false,
  at   timestamptz not null default now()
);
create index if not exists chat_dest on tama.chat (dest, src, id);
create index if not exists chat_src on tama.chat (src, dest, id);

create table if not exists tama.duels (          -- Spiele zu zweit, Zug um Zug
  id    bigint generated always as identity primary key,
  a     text not null references tama.players(id) on delete cascade,
  b     text references tama.players(id) on delete cascade,      -- leer = wartet auf irgendjemanden
  game  text not null,
  seed  int  not null default floor(random() * 1000000)::int,
  moves int[] not null default '{}',
  turn  smallint not null default 0,             -- 0 = a, 1 = b
  win   smallint,                                -- 0 = a, 1 = b, 2 = unentschieden, leer = läuft noch
  at    timestamptz not null default now()
);
create index if not exists duels_a on tama.duels (a);
create index if not exists duels_b on tama.duels (b);

create table if not exists tama.spots (          -- wer ist gerade wo (Abflughalle, Urlaubsort)
  player text primary key references tama.players(id) on delete cascade,
  spot   text not null,
  x      int  not null default 0,
  act    text not null default '',
  at     timestamptz not null default now()
);
create index if not exists spots_spot on tama.spots (spot, at);

create table if not exists tama.rude (word text primary key);  -- im Chat verboten, gilt ab Wortanfang

create table if not exists tama.owner_log (      -- was Owner geändert haben
  id bigint generated always as identity primary key, who text not null, what text not null, whom text, x jsonb, at timestamptz not null default now()
);

alter table tama.chat      enable row level security;
alter table tama.duels     enable row level security;
alter table tama.spots     enable row level security;
alter table tama.rude      enable row level security;
alter table tama.owner_log enable row level security;
revoke all on all tables in schema tama from public, anon, authenticated;

insert into tama.rude values
  ('arsch'), ('fick'), ('gefick'), ('verfick'), ('fotze'), ('hure'), ('nutte'), ('wichs'), ('schlampe'), ('missgeburt'), ('spast'), ('schwuchtel'), ('kanake'), ('neger'), ('hitler'), ('nazi'),
  ('titten'), ('nackt'), ('penis'), ('vagina'), ('porn'), ('sex\M'), ('sexy\M'), ('bring dich um'), ('töte dich'), ('verpiss'),
  ('fuck'), ('shit'), ('bitch'), ('cunt'), ('whore'), ('slut'), ('fag'), ('nigg'), ('dick\M'), ('cock\M'), ('rape'), ('nudes?\M'), ('kys\M'), ('kill yourself'),
  ('kurw'), ('chuj'), ('jeb'), ('pierdol'), ('pizd'), ('suka\M'), ('orospu'), ('siktir'), ('amk\M'), ('хуй'), ('хуе'), ('пизд'), ('ебат'), ('ебан'), ('бляд'), ('блят'), ('сука\M'), ('сучка'),
  ('puta'), ('mierda'), ('pendejo'), ('putain'), ('salope'), ('connard'), ('encul'), ('cazzo'), ('stronz'), ('puttana'), ('vaffan'), ('caralho'), ('foda'), ('kanker'), ('hoer\M')
on conflict do nothing;

-- ==================== Version 7: Events, Umfragen, Geschenkcodes, Titel ====================

alter table tama.players add column if not exists title text not null default '';       -- steht unter dem Namen, vergibt der Owner

alter table tama.players add column if not exists perks text[] not null default '{}';     -- vom Owner verliehene Felle, Kleidung und Spuren

create table if not exists tama.events (         -- was gerade für alle läuft
  id    bigint generated always as identity primary key,
  kind  text not null,
  x     jsonb not null default '{}'::jsonb,
  at    timestamptz not null default now(),
  until timestamptz not null
);
create index if not exists events_until on tama.events (until);

create table if not exists tama.votes (          -- eine Stimme pro Spieler und Umfrage
  event  bigint not null references tama.events(id) on delete cascade,
  player text not null references tama.players(id) on delete cascade,
  pick   smallint not null check (pick between 0 and 3),
  primary key (event, player)
);

create table if not exists tama.codes (          -- Geschenkcodes
  code  text primary key check (code ~ '^[A-Z0-9]{3,16}$'),
  t     int not null default 0,                  -- Leckerli
  i     text not null default '',                -- Kleidungsstück
  m     text not null default '',                -- Nachricht dazu
  max   int not null default 100,                -- so oft einlösbar
  used  int not null default 0,
  maker text not null references tama.players(id) on delete cascade,
  at    timestamptz not null default now(),
  until timestamptz not null
);

create table if not exists tama.code_used (
  code   text not null references tama.codes(code) on delete cascade,
  player text not null references tama.players(id) on delete cascade,
  primary key (code, player)
);

alter table tama.events    enable row level security;
alter table tama.votes     enable row level security;
alter table tama.codes     enable row level security;
alter table tama.code_used enable row level security;
revoke all on all tables in schema tama from public, anon, authenticated;

-- Laufende Events, bei Umfragen mit Stimmen und der eigenen Wahl
create or replace function tama.events_for(p_id text) returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', e.id, 'k', e.kind, 'x', e.x, 'left', ceil(extract(epoch from e.until - now()))::int)
    || case when e.kind = 'poll' then jsonb_build_object('my', (select v.pick from tama.votes v where v.event = e.id and v.player = p_id),
      'v', (select jsonb_agg((select count(*) from tama.votes v where v.event = e.id and v.pick = g) order by g) from generate_series(0, 3) g)) else '{}'::jsonb end order by e.id), '[]'::jsonb)
  from tama.events e where e.until > now()
$$;

create or replace function tama.is_locked(p_id text) returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from tama.players where id = p_id and lock_until > now()) $$;

-- Was andere von einem Spieler sehen
create or replace function tama.card(p tama.players) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('id', p.id, 'n', p.name, 'd', p.dog, 'l', p.level, 'g', p.golds, 'r', p.role, 'ti', p.title, 'pk', p.perks,
    'ago', floor(extract(epoch from now() - p.seen))::int,
    'look', jsonb_build_object('hair', p.home -> 'hair', 'wear', p.home -> 'wear', 'age', p.home -> 'age'))
$$;

create or replace function tama.duel_json(d tama.duels, p_id text) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('id', d.id, 'g', d.game, 'seed', d.seed, 'me', case when d.a = p_id then 0 else 1 end, 'moves', to_jsonb(d.moves), 'turn', d.turn, 'win', d.win,
    'ago', floor(extract(epoch from now() - d.at))::int, 'who', (select tama.card(p) from tama.players p where p.id = case when d.a = p_id then d.b else d.a end))
$$;

-- Freunde, Anfragen, Post, Duelle und ungelesene Nachrichten eines Spielers
create or replace function tama.state(p_id text) returns jsonb language sql stable security definer set search_path = '' as $$
  with pairs as (
    select case when f.a = p_id then f.b else f.a end as other, f.ok, f.asker = p_id as mine, f.at
    from tama.friends f where f.a = p_id or f.b = p_id
  )
  select jsonb_build_object(
    'ok', true, 'code', me.code, 'name', me.name, 'week', tama.week(), 'role', me.role, 'chat', me.chat, 'title', me.title, 'perks', me.perks, 'events', tama.events_for(p_id),
    'locked', greatest(0, coalesce(ceil(extract(epoch from me.lock_until - now())), 0))::bigint,
    'friends', coalesce((select jsonb_agg(tama.card(p) || jsonb_build_object('chat', p.chat,
        'new', (select count(*) from tama.chat c where c.dest = p_id and c.src = p.id and not c.seen),
        'spot', (select s.spot from tama.spots s where s.player = p.id and s.at > now() - interval '25 seconds'),
        'gift', exists (select 1 from tama.parcels q where q.src = p_id and q.dest = p.id and q.day = (now() at time zone 'Europe/Berlin')::date))
        order by p.seen desc) from pairs x join tama.players p on p.id = x.other where x.ok), '[]'::jsonb),
    'asks', coalesce((select jsonb_agg(tama.card(p) order by x.at desc) from pairs x join tama.players p on p.id = x.other where not x.ok and not x.mine), '[]'::jsonb),
    'sent', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'n', p.name, 'd', p.dog) order by x.at desc) from pairs x join tama.players p on p.id = x.other where not x.ok and x.mine), '[]'::jsonb),
    'duels', coalesce((select jsonb_agg(tama.duel_json(d, p_id) order by d.at desc) from (select * from tama.duels t where (t.a = p_id or t.b = p_id) and (t.win is null or t.at > now() - interval '7 days') order by t.at desc limit 40) d), '[]'::jsonb),
    'post', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'from', m.src, 'n', p.name, 'd', p.dog, 'k', m.kind, 'x', m.data,
        'ago', floor(extract(epoch from now() - m.at))::int) order by m.id) from tama.post m join tama.players p on p.id = m.src where m.dest = p_id), '[]'::jsonb))
  from tama.players me where me.id = p_id
$$;

create or replace function tama.tidy() returns void language plpgsql security definer set search_path = '' as $$
begin
  delete from tama.limits where until < now();
  delete from tama.moves where until < now();
  delete from tama.post where at < now() - interval '60 days';
  delete from tama.parcels where day < current_date - 3;
  delete from tama.scores where week > 0 and at < now() - interval '30 days';
  delete from tama.friends where not ok and at < now() - interval '60 days';
  delete from tama.chat where at < now() - interval '14 days';
  delete from tama.duels where at < now() - interval '21 days' or (win is not null and at < now() - interval '8 days') or (b is null and at < now() - interval '3 days');
  delete from tama.spots where at < now() - interval '1 hour';
  delete from tama.events where until < now() - interval '14 days';
  delete from tama.codes where until < now() - interval '30 days';
end $$;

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
    if v_name <> '' and v_name <> me.name and tama.name_key(v_name) is distinct from me.bad_key then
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

-- Leaderboard: p_scope ist "alle", "woche" oder "freunde"
create or replace function public.tama_board(p_id text, p_key text, p_game text, p_scope text default 'alle') returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare wk int := case when p_scope = 'woche' then tama.week() else 0 end; r jsonb; mine int; place int;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  select coalesce(jsonb_agg(t.x order by t.best desc, t.at), '[]'::jsonb) into r from (
    select s.best, s.at, jsonb_build_object('id', p.id, 'n', p.name, 'd', p.dog, 's', s.best, 'r', p.role, 'ti', p.title, 'pk', p.perks,
      'look', jsonb_build_object('hair', p.home -> 'hair', 'wear', p.home -> 'wear')) as x
    from tama.scores s join tama.players p on p.id = s.player
    where s.game = p_game and s.week = wk and (p.id = p_id or (p.listed and coalesce(p.lock_until, 'epoch') < now())) and not tama.is_blocked(p_id, p.id)
      and (p_scope <> 'freunde' or p.id = p_id or tama.are_friends(p_id, p.id))
    order by s.best desc, s.at limit 50) t;
  select s.best into mine from tama.scores s where s.player = p_id and s.game = p_game and s.week = wk;
  if mine is not null then
    select 1 + count(*) into place from tama.scores s join tama.players p on p.id = s.player
    where s.game = p_game and s.week = wk and s.best > mine and p.listed and coalesce(p.lock_until, 'epoch') < now() and (p_scope <> 'freunde' or tama.are_friends(p_id, p.id));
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
  if p.id is null or (p.id <> p_id and (tama.is_blocked(p_id, p.id) or tama.is_locked(p.id))) then return '{"error":"nobody"}'; end if;
  return jsonb_build_object('ok', true, 'who', tama.card(p), 'self', p.id = p_id, 'friend', tama.are_friends(p_id, p.id));
end $$;

-- Freundschaft anfragen. Hat der andere schon gefragt, seid ihr sofort befreundet.
create or replace function public.tama_ask(p_id text, p_key text, p_to text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare f tama.friends;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if tama.is_locked(p_id) then return '{"error":"locked"}'; end if;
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

-- Freund entfernen, auf Wunsch auch blockieren und melden. Zur Meldung gehören die letzten Chatnachrichten.
create or replace function public.tama_part(p_id text, p_key text, p_other text, p_block boolean default false, p_report boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if p_block and p_other <> p_id and exists (select 1 from tama.players where id = p_other) then
    insert into tama.blocks (who, whom) values (p_id, p_other) on conflict do nothing;
    if p_report and tama.allow(p_id, 'melden', 10, 86400) then
      insert into tama.reports (who, whom, name, note) select p_id, id, name,
        (select jsonb_agg(jsonb_build_object('me', c.src = p_id, 't', c.text, 'at', to_char(c.at at time zone 'Europe/Berlin', 'DD.MM. HH24:MI')) order by c.id)
          from (select * from tama.chat where (src = p_id and dest = p_other) or (src = p_other and dest = p_id) order by id desc limit 20) c)
        from tama.players where id = p_other;
    end if;
  end if;
  delete from tama.friends where a = least(p_id, p_other) and b = greatest(p_id, p_other);
  delete from tama.post where dest = p_id and src = p_other;
  delete from tama.chat where (src = p_id and dest = p_other) or (src = p_other and dest = p_id);
  delete from tama.duels where (a = p_id and b = p_other) or (a = p_other and b = p_id);
  return tama.state(p_id);
end $$;

-- Etwas in den Briefkasten eines Freundes legen. "trip" = war mit deinem Hund unterwegs, "come" = wartet dort auf dich, "chat" = möchte chatten
create or replace function public.tama_send(p_id text, p_key text, p_to text, p_kind text, p_gift text default null, p_word int default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if tama.is_locked(p_id) then return '{"error":"locked"}'; end if;
  if p_kind is null or p_kind not in ('visit', 'parcel', 'wave', 'trip', 'come', 'chat') or (p_gift is not null and p_gift !~ '^[a-z]{1,16}$') then return '{"error":"bad"}'; end if;
  if not tama.are_friends(p_id, p_to) then return '{"error":"nobody"}'; end if;
  if p_kind = 'parcel' then
    insert into tama.parcels (src, dest, day) values (p_id, p_to, (now() at time zone 'Europe/Berlin')::date) on conflict do nothing;
    if not found then return '{"error":"today"}'; end if;
  elsif not tama.allow(p_id, p_kind || p_to, case when p_kind = 'chat' then 2 else 12 end, 3600) then return '{"error":"slow"}';
  end if;
  insert into tama.post (dest, src, kind, data) values (p_to, p_id, p_kind,
    jsonb_strip_nulls(jsonb_build_object('g', p_gift, 'w', case when p_word between 0 and 30 then p_word end)));
  delete from tama.post where dest = p_to and id not in (select id from tama.post where dest = p_to order by id desc limit 40);
  return '{"ok":true}';
end $$;

-- ---------- Chat ----------

create or replace function tama.chat_problem(p text) returns text language plpgsql stable security definer set search_path = '' as $$
declare low text := lower(p); plain text := translate(lower(p), '013457@$', 'oieastas');
begin
  if length(regexp_replace(p, '[^0-9]', '', 'g')) >= 6 or low ~ '(https?:|www\.|[[:alnum:]]@[[:alnum:]]|[[:alnum:]]\.(de|com|net|org|io|gg|tv|me|app|ru|pl|fr|it|es|nl|eu|co|info|xyz|link|ly|ua|tr)\M)' then return 'contact'; end if;
  if exists (select 1 from tama.rude where low ~ ('\m' || word) or plain ~ ('\m' || word)) then return 'rude'; end if;
  return null;
end $$;

create or replace function tama.chat_since(p_id text, p_other text, p_after bigint) returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('ok', true, 'on', p.chat, 'ago', floor(extract(epoch from now() - p.seen))::int,
    'read', coalesce((select max(id) from tama.chat where src = p_id and dest = p_other and seen), 0),
    'list', coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'me', c.src = p_id, 't', c.text, 'ago', floor(extract(epoch from now() - c.at))::int) order by c.id)
      from (select * from tama.chat where ((src = p_id and dest = p_other) or (src = p_other and dest = p_id)) and id > coalesce(p_after, 0) order by id desc limit 100) c), '[]'::jsonb))
  from tama.players p where p.id = p_other
$$;

create or replace function public.tama_chat_on(p_id text, p_key text, p_on boolean) returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  update tama.players set chat = coalesce(p_on, false) where id = p_id;
  if not coalesce(p_on, false) then delete from tama.chat where src = p_id or dest = p_id; end if;
  return '{"ok":true}';
end $$;

create or replace function public.tama_chat_read(p_id text, p_key text, p_other text, p_after bigint default 0) returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if not tama.allow(p_id, 'lesen', 2400, 3600) then return '{"error":"slow"}'; end if;
  if not tama.are_friends(p_id, p_other) then return '{"error":"nobody"}'; end if;
  update tama.chat set seen = true where dest = p_id and src = p_other and not seen;
  update tama.players set seen = now() where id = p_id and seen < now() - interval '20 seconds';
  return tama.chat_since(p_id, p_other, p_after);
end $$;

create or replace function public.tama_chat_send(p_id text, p_key text, p_to text, p_text text, p_after bigint default 0) returns jsonb language plpgsql security definer set search_path = '' as $$
declare me tama.players; t text := btrim(regexp_replace(regexp_replace(coalesce(p_text, ''), '[[:cntrl:]<>]', ' ', 'g'), '\s+', ' ', 'g')); bad text;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  select * into me from tama.players where id = p_id;
  if me.lock_until > now() then return '{"error":"locked"}'; end if;
  if me.mute_until > now() then return '{"error":"mute"}'; end if;
  if char_length(t) not between 1 and 200 then return '{"error":"bad"}'; end if;
  if not tama.are_friends(p_id, p_to) then return '{"error":"nobody"}'; end if;
  if not me.chat or not (select chat from tama.players where id = p_to) then return '{"error":"chat_off"}'; end if;
  if not tama.allow(p_id, 'chat', 20, 60) or not tama.allow(p_id, 'chatstunde', 400, 3600) then return '{"error":"slow"}'; end if;
  bad := tama.chat_problem(t); if bad is not null then return jsonb_build_object('error', bad); end if;
  insert into tama.chat (src, dest, text) values (p_id, p_to, t);
  delete from tama.chat where id in (select id from tama.chat where (src = p_id and dest = p_to) or (src = p_to and dest = p_id) order by id desc offset 200);
  return tama.chat_since(p_id, p_to, p_after);
end $$;

-- ---------- Duelle ----------

-- Neues Spiel gegen einen Freund (p_to) oder gegen irgendjemanden (p_to leer)
create or replace function public.tama_duel_new(p_id text, p_key text, p_game text, p_to text default null) returns jsonb language plpgsql security definer set search_path = '' as $$
declare d tama.duels;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if tama.is_locked(p_id) then return '{"error":"locked"}'; end if;
  if p_game is null or p_game !~ '^[a-z]{2,10}(:[a-z]{2,10})?$' then return '{"error":"bad"}'; end if;
  if not tama.allow(p_id, 'duell', 60, 3600) then return '{"error":"slow"}'; end if;
  if (select count(*) from tama.duels where (a = p_id or b = p_id) and win is null) >= 30 then return '{"error":"many"}'; end if;
  if p_to is null then
    select * into d from tama.duels t where t.a = p_id and t.b is null and t.game = p_game and t.win is null limit 1;
    if d.id is null then
      select * into d from tama.duels t where t.b is null and t.a <> p_id and t.game = p_game and t.win is null and not tama.is_blocked(p_id, t.a) and not tama.is_locked(t.a) order by t.at limit 1 for update skip locked;
      if d.id is not null then update tama.duels set b = p_id, at = now() where id = d.id returning * into d;
      else insert into tama.duels (a, game) values (p_id, p_game) returning * into d; end if;
    end if;
  else
    if not tama.are_friends(p_id, p_to) then return '{"error":"nobody"}'; end if;
    select * into d from tama.duels t where t.game = p_game and t.win is null and ((t.a = p_id and t.b = p_to) or (t.a = p_to and t.b = p_id)) limit 1;
    if d.id is null then insert into tama.duels (a, b, game) values (p_id, p_to, p_game) returning * into d; end if;
  end if;
  return jsonb_build_object('ok', true, 'duel', tama.duel_json(d, p_id));
end $$;

create or replace function public.tama_duel_get(p_id text, p_key text, p_duel bigint) returns jsonb language plpgsql security definer set search_path = '' as $$
declare d tama.duels;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if not tama.allow(p_id, 'schauen', 2400, 3600) then return '{"error":"slow"}'; end if;
  update tama.players set seen = now() where id = p_id and seen < now() - interval '20 seconds';
  select * into d from tama.duels where id = p_duel and (a = p_id or b = p_id);
  if d.id is null then return '{"error":"nobody"}'; end if;
  return jsonb_build_object('ok', true, 'duel', tama.duel_json(d, p_id));
end $$;

-- Ein Zug. p_n = Zahl der Züge davor (verhindert doppelte Züge), p_next = wer als Nächster dran ist, p_win = Ergebnis, falls das Spiel vorbei ist
create or replace function public.tama_duel_move(p_id text, p_key text, p_duel bigint, p_n int, p_move int, p_next int, p_win int default null) returns jsonb language plpgsql security definer set search_path = '' as $$
declare d tama.duels; me int;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if tama.is_locked(p_id) then return '{"error":"locked"}'; end if;
  if not tama.allow(p_id, 'zug', 1200, 3600) then return '{"error":"slow"}'; end if;
  select * into d from tama.duels where id = p_duel and (a = p_id or b = p_id) for update;
  if d.id is null then return '{"error":"nobody"}'; end if; me := case when d.a = p_id then 0 else 1 end;
  if p_move is null or p_move not between 0 and 10000000 or p_next is null or p_next not in (0, 1) or p_win not in (0, 1, 2) then return '{"error":"bad"}'; end if;
  if d.win is null and d.turn = me and cardinality(d.moves) = p_n and p_n < 400 then
    update tama.duels set moves = moves || p_move, turn = p_next, win = p_win, at = now() where id = d.id returning * into d;
  end if;
  return jsonb_build_object('ok', true, 'duel', tama.duel_json(d, p_id));
end $$;

create or replace function public.tama_duel_quit(p_id text, p_key text, p_duel bigint) returns jsonb language plpgsql security definer set search_path = '' as $$
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  delete from tama.duels where id = p_duel and a = p_id and b is null;
  update tama.duels set win = case when a = p_id then 1 else 0 end, at = now() where id = p_duel and (a = p_id or b = p_id) and win is null;
  return tama.state(p_id);
end $$;

-- ---------- Wer ist gerade hier? ----------

create or replace function public.tama_here(p_id text, p_key text, p_spot text default null, p_x int default 0, p_act text default '') returns jsonb language plpgsql security definer set search_path = '' as $$
declare r jsonb;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if p_spot is null then delete from tama.spots where player = p_id; return '{"ok":true,"list":[]}'; end if;
  if tama.is_locked(p_id) then return '{"error":"locked"}'; end if;
  if p_spot !~ '^[a-z]{2,16}$' or coalesce(p_act, '') !~ '^[a-z]{0,12}$' then return '{"error":"bad"}'; end if;
  if not tama.allow(p_id, 'hier', 2400, 3600) then return '{"error":"slow"}'; end if;
  if p_act = 'geist' and exists (select 1 from tama.players where id = p_id and role = 'owner') then delete from tama.spots where player = p_id;   -- der Owner darf unsichtbar sein
  else insert into tama.spots (player, spot, x, act, at) values (p_id, p_spot, least(20000, greatest(-20000, coalesce(p_x, 0))), coalesce(p_act, ''), now())
    on conflict (player) do update set spot = excluded.spot, x = excluded.x, act = excluded.act, at = excluded.at;
  end if;
  select coalesce(jsonb_agg(t.j), '[]'::jsonb) into r from (
    select tama.card(p) || jsonb_build_object('x', s.x, 'act', s.act, 'pal', tama.are_friends(p_id, p.id)) as j
    from tama.spots s join tama.players p on p.id = s.player
    where s.spot = p_spot and s.player <> p_id and s.at > now() - interval '14 seconds' and not tama.is_blocked(p_id, p.id) and coalesce(p.lock_until, 'epoch') < now()
      and (p.listed or tama.are_friends(p_id, p.id))
    order by tama.are_friends(p_id, p.id) desc, s.at desc limit 12) t;
  return jsonb_build_object('ok', true, 'list', r, 'ev', (select coalesce(max(id), 0) from tama.events where until > now()));
end $$;

-- ---------- Umfragen und Geschenkcodes ----------

create or replace function public.tama_vote(p_id text, p_key text, p_event bigint, p_pick int) returns jsonb language plpgsql security definer set search_path = '' as $$
declare e tama.events;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if tama.is_locked(p_id) then return '{"error":"locked"}'; end if;
  if not tama.allow(p_id, 'stimme', 60, 3600) then return '{"error":"slow"}'; end if;
  select * into e from tama.events where id = p_event and kind = 'poll' and until > now();
  if e.id is null then return '{"error":"over"}'; end if;
  if p_pick is null or p_pick < 0 or p_pick >= jsonb_array_length(e.x -> 'a') then return '{"error":"bad"}'; end if;
  insert into tama.votes (event, player, pick) values (p_event, p_id, p_pick) on conflict (event, player) do update set pick = excluded.pick;
  return jsonb_build_object('ok', true, 'events', tama.events_for(p_id));
end $$;

-- Das Geschenk kommt als Post, so geht es auch bei schlechter Verbindung nicht verloren
create or replace function public.tama_code(p_id text, p_key text, p_code text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare c tama.codes; k text := upper(regexp_replace(coalesce(p_code, ''), '[^A-Za-z0-9]', '', 'g'));
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if tama.is_locked(p_id) then return '{"error":"locked"}'; end if;
  if not tama.allow(p_id, 'code', 20, 3600) then return '{"error":"slow"}'; end if;
  select * into c from tama.codes where code = k and until > now() for update;
  if c.code is null then return '{"error":"code"}'; end if;
  if exists (select 1 from tama.code_used where code = k and player = p_id) then return '{"error":"code_used"}'; end if;
  if c.used >= c.max then return '{"error":"code_gone"}'; end if;
  insert into tama.code_used (code, player) values (k, p_id); update tama.codes set used = used + 1 where code = k;
  insert into tama.post (dest, src, kind, data) values (p_id, c.maker, 'owner', jsonb_build_object('t', c.t, 'm', c.m, 'i', c.i, 'c', k));
  return '{"ok":true}';
end $$;

-- ---------- Owner ----------
-- Owner wirst du nur hier in der Datenbank:  update tama.players set role = 'owner' where name_key = tama.name_key('Benutzername');

create or replace function tama.owner_card(p tama.players) returns jsonb language sql stable set search_path = '' as $$
  select tama.card(p) || jsonb_build_object('mute', greatest(0, coalesce(ceil(extract(epoch from p.mute_until - now())), 0))::bigint, 'lock', greatest(0, coalesce(ceil(extract(epoch from p.lock_until - now())), 0))::bigint)
$$;

create or replace function public.tama_owner(p_id text, p_key text, p_do text, p_who text default null, p_x jsonb default '{}'::jsonb) returns jsonb language plpgsql security definer set search_path = '' as $$
declare t tama.players; h int; bad text; v text; n int; w text; ends timestamptz; x jsonb;
begin
  if not tama.knows(p_id, p_key) then return '{"error":"key"}'; end if;
  if not exists (select 1 from tama.players where id = p_id and role = 'owner') then return '{"error":"owner"}'; end if;
  if p_do = 'look' then
    return jsonb_build_object('ok', true, 'all', (select count(*) from tama.players), 'day', (select count(*) from tama.players where seen > now() - interval '1 day'), 'now', (select count(*) from tama.players where seen > now() - interval '3 minutes'),
      'reports', coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'name', r.name, 'note', r.note, 'ago', floor(extract(epoch from now() - r.at))::int,
        'by', (select name from tama.players where id = r.who), 'who', (select tama.owner_card(p) from tama.players p where p.id = r.whom)) order by r.id desc) from (select * from tama.reports where not done order by id desc limit 50) r), '[]'::jsonb));
  end if;
  if p_do = 'find' then
    v := tama.name_key(coalesce(p_x ->> 'q', ''));
    return jsonb_build_object('ok', true, 'list', coalesce((select jsonb_agg(tama.owner_card(p) order by p.seen desc) from (select * from tama.players q where v = '' or strpos(q.name_key, v) > 0 or q.code = upper(v) order by q.seen desc limit 30) p), '[]'::jsonb));
  end if;
  if p_do = 'stats' then
    return jsonb_build_object('ok', true, 'all', (select count(*) from tama.players), 'now', (select count(*) from tama.players where seen > now() - interval '3 minutes'),
      'day', (select count(*) from tama.players where seen > now() - interval '1 day'), 'week', (select count(*) from tama.players where seen > now() - interval '7 days'),
      'pals', (select count(*) from tama.friends where ok), 'duels', (select count(*) from tama.duels where win is null and b is not null), 'chat', (select count(*) from tama.chat where at > now() - interval '1 day'),
      'new', (select jsonb_agg((select count(*) from tama.players p where (p.created at time zone 'Europe/Berlin')::date = (now() at time zone 'Europe/Berlin')::date - g) order by g desc) from generate_series(0, 13) g),
      'games', coalesce((select jsonb_agg(jsonb_build_object('g', q.game, 'n', q.n) order by q.n desc, q.game) from (select game, count(*) n from tama.scores where week = 0 and game <> 'gesamt' group by game order by count(*) desc, game limit 5) q), '[]'::jsonb),
      'here', coalesce((select jsonb_agg(tama.owner_card(p) || jsonb_build_object('spot', (select s.spot from tama.spots s where s.player = p.id and s.at > now() - interval '25 seconds')) order by p.seen desc) from (select * from tama.players where seen > now() - interval '3 minutes' order by seen desc limit 30) p), '[]'::jsonb));
  end if;
  if p_do = 'log' then
    return jsonb_build_object('ok', true, 'list', coalesce((select jsonb_agg(jsonb_build_object('w', l.what, 'x', l.x, 'n', (select name from tama.players where id = l.whom), 'ago', floor(extract(epoch from now() - l.at))::int) order by l.id desc) from (select * from tama.owner_log order by id desc limit 40) l), '[]'::jsonb));
  end if;
  if p_do = 'codes' then
    return jsonb_build_object('ok', true, 'list', coalesce((select jsonb_agg(jsonb_build_object('c', c.code, 't', c.t, 'i', c.i, 'max', c.max, 'used', c.used, 'left', ceil(extract(epoch from c.until - now()))::int) order by c.at desc) from tama.codes c where c.until > now()), '[]'::jsonb));
  end if;
  if p_do = 'done' then update tama.reports set done = true where id = (p_x ->> 'id')::bigint; return '{"ok":true}'; end if;
  if not tama.allow(p_id, 'owner', 300, 3600) then return '{"error":"slow"}'; end if;
  if p_who is not null then select * into t from tama.players where id = p_who; if t.id is null then return '{"error":"nobody"}'; end if; end if;
  if p_do in ('gift', 'code', 'draw') then
    n := least(1000, greatest(0, coalesce((p_x ->> 't')::int, 0))); v := left(btrim(regexp_replace(coalesce(p_x ->> 'm', ''), '[[:cntrl:]<>]', ' ', 'g')), 200);
    w := coalesce(p_x ->> 'i', ''); if w !~ '^[a-z]{0,16}$' then return '{"error":"bad"}'; end if;
  end if;
  if p_do in ('event', 'code') then ends := now() + make_interval(secs => least(2592000, greatest(20, coalesce((p_x ->> 's')::int, 3600)))); end if;
  if p_do = 'gift' then
    if n = 0 and v = '' and w = '' then return '{"error":"bad"}'; end if;
    insert into tama.post (dest, src, kind, data) select id, p_id, 'owner', jsonb_strip_nulls(jsonb_build_object('t', n, 'm', v, 'i', nullif(w, ''))) from tama.players where p_who is null or id = p_who;
  elsif p_do = 'event' then                      -- startet etwas für alle. Von jeder Sorte läuft nur eins, außer bei Shows, Ansagen, Umfragen und Countdowns.
    v := coalesce(p_x ->> 'k', ''); x := regexp_replace(coalesce(p_x -> 'x', '{}'::jsonb)::text, '[<>]', '', 'g')::jsonb;
    if v !~ '^[a-z0-9]{2,12}$' or jsonb_typeof(x) <> 'object' or length(x::text) > 1500 then return '{"error":"bad"}'; end if;
    if v = 'poll' and (jsonb_typeof(x -> 'a') is distinct from 'array' or jsonb_array_length(x -> 'a') not between 2 and 4) then return '{"error":"bad"}'; end if;
    if v not in ('show', 'say', 'poll', 'count', 'win') then update tama.events set until = now() where kind = v and until > now(); end if;
    if (select count(*) from tama.events where until > now()) >= 20 then return '{"error":"many"}'; end if;
    insert into tama.events (kind, x, until) values (v, x, ends);
  elsif p_do = 'stop' then update tama.events set until = now() where until > now() and (p_x ->> 'id' is null or id = (p_x ->> 'id')::bigint);
  elsif p_do = 'code' then
    v := upper(regexp_replace(coalesce(p_x ->> 'c', ''), '[^A-Za-z0-9]', '', 'g')); if v !~ '^[A-Z0-9]{3,16}$' or (n = 0 and w = '') then return '{"error":"bad"}'; end if;
    if exists (select 1 from tama.codes where code = v) then return '{"error":"code_there"}'; end if;
    insert into tama.codes (code, t, i, m, max, maker, until) values (v, n, w, left(btrim(regexp_replace(coalesce(p_x ->> 'm', ''), '[[:cntrl:]<>]', ' ', 'g')), 200), least(100000, greatest(1, coalesce((p_x ->> 'n')::int, 100))), p_id, ends);
  elsif p_do = 'code_off' then update tama.codes set until = now() where code = p_x ->> 'c' and until > now();
  elsif p_do = 'draw' then                       -- Verlosung unter allen, die diese Woche da waren
    if n = 0 and w = '' then return '{"error":"bad"}'; end if;
    select * into t from tama.players where role <> 'owner' and listed and coalesce(lock_until, 'epoch') < now() and seen > now() - interval '7 days' order by random() limit 1;
    if t.id is null then return '{"error":"nobody"}'; end if; p_who := t.id;
    insert into tama.post (dest, src, kind, data) values (t.id, p_id, 'owner', jsonb_strip_nulls(jsonb_build_object('t', n, 'm', '', 'i', nullif(w, ''), 'win', true)));
    insert into tama.events (kind, x, until) values ('win', jsonb_build_object('n', t.name, 't', n, 'i', w), now() + interval '1 day');
  elsif t.id is null then return '{"error":"nobody"}';
  elsif p_do = 'name' then
    v := btrim(regexp_replace(coalesce(p_x ->> 'name', ''), '\s+', ' ', 'g')); bad := tama.name_problem(p_who, v); if bad is not null then return jsonb_build_object('error', bad); end if;
    update tama.players set bad_key = case when tama.name_key(v) = name_key then bad_key else name_key end, name = v, name_key = tama.name_key(v) where id = p_who;
  elsif p_do = 'title' then
    v := left(btrim(regexp_replace(coalesce(p_x ->> 'ti', ''), '[[:cntrl:]<>]', '', 'g')), 16); update tama.players set title = v where id = p_who;
    if v <> '' and p_who <> p_id then insert into tama.post (dest, src, kind, data) values (p_who, p_id, 'owner', jsonb_build_object('t', 0, 'm', '', 'ti', v)); end if;
  elsif p_do = 'grant' then                      -- Owner-Sachen verleihen oder wegnehmen
    v := coalesce(p_x ->> 'g', ''); if v !~ '^[a-z]{2,16}$' then return '{"error":"bad"}'; end if;
    if coalesce((p_x ->> 'on')::boolean, false) then
      if not v = any(t.perks) and cardinality(t.perks) >= 20 then return '{"error":"many"}'; end if;
      if not v = any(t.perks) and p_who <> p_id then insert into tama.post (dest, src, kind, data) values (p_who, p_id, 'owner', jsonb_build_object('t', 0, 'm', '', 'g', v)); end if;
      update tama.players set perks = array_append(array_remove(perks, v), v) where id = p_who;
    else update tama.players set perks = array_remove(perks, v) where id = p_who; end if;
  elsif p_do in ('mute', 'lock') then
    if t.role = 'owner' then return '{"error":"self"}'; end if; h := least(87600, greatest(0, coalesce((p_x ->> 'h')::int, 0)));
    if p_do = 'mute' then update tama.players set mute_until = case when h > 0 then now() + make_interval(hours => h) end where id = p_who;
    else update tama.players set lock_until = case when h > 0 then now() + make_interval(hours => h) end where id = p_who; delete from tama.spots where player = p_who; end if;
  else return '{"error":"bad"}'; end if;
  insert into tama.owner_log (who, what, whom, x) values (p_id, p_do, p_who, p_x);
  select * into t from tama.players where id = p_who;
  return jsonb_build_object('ok', true, 'who', case when t.id is null then null else tama.owner_card(t) end);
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
