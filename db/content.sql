-- 콘텐츠 DB 초안 (PostgreSQL, Supabase 기준). 설명은 docs/content-db.md 참고.
-- 원본 표는 비공개 스키마(content)에 두고, 사이트 빌드는 공개용 뷰(api)만 읽습니다.

create schema content;
create schema api;

-- 링크 목록 검사: [{ "label": "...", "url": "https://...", "lang": "중국어" }]
create function content.valid_links(v jsonb) returns boolean
language sql immutable as $$
  select case when jsonb_typeof(v) <> 'array' then false else not exists (
    select 1 from jsonb_array_elements(v) e
    where jsonb_typeof(e) <> 'object'
       or coalesce(btrim(e->>'label'), '') = ''
       or coalesce(e->>'url', '') !~ '^https?://[^[:space:]]+$'
  ) end
$$;

-- 장소, 근무지 등: [{ "label": "...", "value": "..." }]
create function content.valid_details(v jsonb) returns boolean
language sql immutable as $$
  select case when jsonb_typeof(v) <> 'array' then false else not exists (
    select 1 from jsonb_array_elements(v) e
    where jsonb_typeof(e) <> 'object'
       or coalesce(btrim(e->>'label'), '') = ''
       or coalesce(btrim(e->>'value'), '') = ''
  ) end
$$;

-- 이미지. 파일은 저장소(Storage)에, 여기에는 정보만 보관
create table content.media (
  id uuid primary key default gen_random_uuid(),
  path text not null unique,
  width int not null check (width > 0),
  height int not null check (height > 0),
  alt text not null default '',
  source_url text check (source_url ~ '^https?://'),
  created_at timestamptz not null default now()
);

-- 공지사항
create table content.notices (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9-]+$' and slug !~ '^[0-9]+$'),
  status text not null default 'draft' check (status in ('draft', 'published', 'removed')),
  posted_on date not null default (now() at time zone 'Asia/Seoul')::date,
  title text not null check (btrim(title) <> ''),
  paragraphs text[] not null check (cardinality(paragraphs) > 0),
  links jsonb not null default '[]' check (content.valid_links(links)),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 행사. 예정 행사와 지난 행사를 한 표에서 관리하고 날짜로 구분
create table content.events (
  id uuid primary key default gen_random_uuid(),
  status text not null default 'draft' check (status in ('draft', 'published', 'removed')),
  starts_on date not null,
  -- 2016-02처럼 달까지만 확인된 행사는 month, starts_on은 그달 1일
  date_precision text not null default 'day' check (date_precision in ('day', 'month')),
  start_time time,
  title text not null check (btrim(title) <> ''),
  forum_no int unique check (forum_no > 0),
  topic text,
  place text,
  note text,
  info_url text check (info_url ~ '^https?://'),
  apply_url text check (apply_url ~ '^https?://'),
  source_name text,
  source_url text check (source_url ~ '^https?://'),
  source_lang text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (date_precision = 'day' or extract(day from starts_on) = 1),
  check ((source_name is null) = (source_url is null))
);

-- 동문 소식
create table content.alumni_posts (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique check (slug ~ '^[a-z0-9-]+$' and slug !~ '^[0-9]+$'),
  category text not null check (category in ('family', 'jobs', 'activity', 'content', 'columns')),
  status text not null default 'draft' check (status in ('draft', 'published', 'removed', 'withdrawn')),
  posted_on date not null default (now() at time zone 'Asia/Seoul')::date,
  title text not null check (btrim(title) <> ''),
  summary text,
  paragraphs text[] not null default '{}',
  details jsonb not null default '[]' check (content.valid_details(details)),
  links jsonb not null default '[]' check (content.valid_links(links)),
  image_id uuid references content.media (id) on delete set null,
  -- 분류별 항목
  ceremony_type text check (ceremony_type in ('예식', '발인')),
  ceremony_at timestamptz,
  employment text check (employment in ('정규직', '계약직', '인턴')),
  deadline date,
  author_name text,
  -- 본인(부고는 유족)이 공개에 동의한 시각. 없으면 게시할 수 없음
  consent_at timestamptz,
  removed_reason text,
  -- 회원 DB를 만들 때 회원 표와 연결
  created_by uuid,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- 링크를 내리는 시각: 예식·발인 72시간 뒤
  links_expire_at timestamptz generated always as (
    ((ceremony_at at time zone 'UTC') + interval '72 hours') at time zone 'UTC'
  ) stored,
  -- 글을 내리는 시각: 경조사는 10일 뒤, 채용공고는 마감일 다음 날 0시(한국 시간)
  expires_at timestamptz generated always as (
    case category
      when 'family' then ((ceremony_at at time zone 'UTC') + interval '240 hours') at time zone 'UTC'
      when 'jobs' then (deadline + 1)::timestamp at time zone 'Asia/Seoul'
    end
  ) stored,
  check ((category = 'family') = (ceremony_type is not null and ceremony_at is not null)),
  check (category = 'family' or (ceremony_type is null and ceremony_at is null)),
  check ((category = 'jobs') = (employment is not null)),
  check (category = 'jobs' or deadline is null),
  check ((category = 'columns') = (author_name is not null)),
  check (category <> 'columns' or cardinality(paragraphs) > 0),
  check (category <> 'content' or jsonb_array_length(links) > 0),
  check (category in ('activity', 'content') or image_id is null),
  check (status <> 'published' or consent_at is not null),
  check (status <> 'removed' or removed_reason is not null)
);
create index on content.alumni_posts (category, posted_on desc) where status = 'published';
create index on content.alumni_posts (expires_at) where expires_at is not null;

-- 모교소식. url이 같으면 같은 글로 보고 중복 등록을 막음
create table content.feed_items (
  id text primary key,
  status text not null default 'draft' check (status in ('draft', 'published', 'removed')),
  category text not null check (category in
    ('campus', 'research', 'events', 'notice', 'alumni', 'heritage', 'ug_adm', 'grad_adm', 'is_notice')),
  badge text not null,
  posted_on date not null,
  title_ko text not null check (btrim(title_ko) <> ''),
  summary_ko text not null,
  title_original text not null,
  lang text not null default 'zh-Hans' check (lang in ('zh-Hans', 'en')),
  url text not null unique check (url ~ '^https?://'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 변경 이력. 삭제한 경조사 내용이 남지 않도록 제목과 본문은 기록하지 않음
create table content.change_log (
  id bigint generated always as identity primary key,
  table_name text not null,
  row_id text not null,
  action text not null check (action in ('insert', 'update', 'delete')),
  old_status text,
  new_status text,
  changed_by text not null default current_user,
  changed_at timestamptz not null default now()
);

create function content.set_updated_at() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  return new;
end $$;

create function content.write_log() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into content.change_log (table_name, row_id, action, old_status, new_status, changed_by)
  values (
    tg_table_name,
    case when tg_op = 'DELETE' then old.id::text else new.id::text end,
    lower(tg_op),
    case when tg_op <> 'INSERT' then old.status end,
    case when tg_op <> 'DELETE' then new.status end,
    session_user
  );
  return null;
end $$;

do $$
declare t text;
begin
  foreach t in array array['notices', 'events', 'alumni_posts', 'feed_items'] loop
    execute format('create trigger set_updated_at before update on content.%I for each row execute function content.set_updated_at()', t);
    execute format('create trigger write_log after insert or update or delete on content.%I for each row execute function content.write_log()', t);
  end loop;
end $$;

-- 매일 실행. 경조사는 기한이 지나면 완전히 삭제하고, 채용공고는 재게시할 수 있게 30일 더 보관
create function content.purge_expired() returns void
language sql security definer set search_path = '' as $$
  update content.alumni_posts set links = '[]'
    where category = 'family' and links_expire_at <= now() and links <> '[]';
  delete from content.alumni_posts
    where category = 'family' and expires_at <= now();
  delete from content.alumni_posts
    where category = 'jobs' and expires_at <= now() - interval '30 days';
$$;

-- 공개용 뷰. 게시 중이고 기한이 지나지 않은 글만, 화면에 필요한 항목만 제공
create view api.notices as
  select slug, posted_on, title, paragraphs, links
  from content.notices where status = 'published';

create view api.events as
  select starts_on, date_precision, start_time, title, forum_no, topic, place, note,
         info_url, apply_url, source_name, source_url, source_lang
  from content.events where status = 'published';

create view api.alumni_posts as
  select p.slug, p.category, p.posted_on, p.title, p.summary, p.paragraphs, p.details,
         case when p.links_expire_at <= now() then '[]'::jsonb else p.links end as links,
         p.ceremony_type, p.ceremony_at, p.employment, p.deadline, p.author_name,
         p.links_expire_at, p.expires_at,
         m.path as image_path, m.width as image_width, m.height as image_height, m.alt as image_alt
  from content.alumni_posts p left join content.media m on m.id = p.image_id
  where p.status = 'published' and (p.expires_at is null or p.expires_at > now());

create view api.feed_items as
  select id, category, badge, posted_on, title_ko, summary_ko, title_original, lang, url
  from content.feed_items where status = 'published';

-- 권한. anon은 로그인하지 않은 접속(사이트 빌드 포함)에 쓰는 Supabase 기본 역할
alter table content.media enable row level security;
alter table content.notices enable row level security;
alter table content.events enable row level security;
alter table content.alumni_posts enable row level security;
alter table content.feed_items enable row level security;
alter table content.change_log enable row level security;
revoke all on schema content from public;
revoke execute on all functions in schema content from public;
grant usage on schema api to anon;
grant select on all tables in schema api to anon;
