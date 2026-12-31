-- 회원 DB 초안 (PostgreSQL). 설명은 docs/member-db.md 참고.
--
-- 이 파일에는 키, 토큰, 실제 회원 정보를 적지 않습니다.
-- 이름 끝이 _enc인 항목은 API 서버가 암호화한 값, _hash인 항목은 비밀키로 만든 HMAC 값입니다.
-- DB는 원래 값과 키를 모두 알지 못합니다.

create schema member;      -- 원본 표. 접속 계정에 권한을 주지 않음
create schema member_api;  -- 접속 계정이 쓸 수 있는 함수만 둠

-- 암호문 형식: 키 버전(1바이트) + IV(12) + 암호문(1 이상) + 인증값(16).
-- 일반 글자는 첫 바이트가 32 이상이므로 암호화하지 않은 값이 실수로 저장되는 일을 막음
create domain member.enc as bytea
  check (octet_length(value) between 30 and 8192 and get_byte(value, 0) between 1 and 31);
create domain member.hash as bytea check (octet_length(value) = 32);

-- ── 회원 ─────────────────────────────────────────────

create table member.members (
  id uuid primary key default gen_random_uuid(),
  status text not null default 'applicant' check (status in ('applicant', 'active', 'suspended')),
  -- 중복 가입 확인 방법: 본인확인(DI) 또는 직접 입력
  identified_by text not null check (identified_by in ('di', 'manual')),
  di_hash member.hash unique,
  -- 연회비를 낸 기간의 마지막 날. 오늘 이후면 정회원
  dues_until date,
  created_at timestamptz not null default now(),
  activated_at timestamptz,
  suspended_at timestamptz,
  suspended_reason text check (suspended_reason in ('false_identity', 'rule_violation', 'account_risk')),
  -- 중복 의심을 사무국이 확인해 문제가 없다고 처리한 시각
  duplicate_cleared_at timestamptz,
  check ((identified_by = 'di') = (di_hash is not null)),
  check (status <> 'active' or activated_at is not null),
  check ((status = 'suspended') = (suspended_at is not null and suspended_reason is not null))
);

create table member.profiles (
  member_id uuid primary key references member.members on delete cascade,
  name_enc member.enc not null,
  name_zh_enc member.enc,
  -- 가입 완료와 유출 통지에 쓰는 이메일
  email_enc member.enc not null,
  updated_at timestamptz not null default now()
);

-- 여러 과정을 다닌 교우는 과정마다 한 줄
create table member.educations (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references member.members on delete cascade,
  level text not null check (level in ('bachelor', 'master', 'doctor', 'nondegree')),
  -- 전공(과정 이름), 학번, 입학·졸업년도를 한 덩어리로 암호화
  detail_enc member.enc not null,
  -- 이름+학과+학번. 학번이 없으면 비움
  student_hash member.hash,
  -- 이름+학과+입학년도 (비학위 과정은 이름+과정 이름+수료년도)
  cohort_hash member.hash not null,
  student_no_forgotten boolean not null default false,
  created_at timestamptz not null default now(),
  check (level <> 'nondegree' or (student_hash is null and not student_no_forgotten)),
  check (level = 'nondegree' or (student_hash is null) = student_no_forgotten)
);
create index on member.educations (member_id);
create index on member.educations (student_hash);
create index on member.educations (cohort_hash);

-- ── 로그인 ───────────────────────────────────────────

-- 로그인 제공자가 준 이메일, 별명, 사진, 토큰은 저장하지 않음
create table member.logins (
  id uuid primary key default gen_random_uuid(),
  member_id uuid not null references member.members on delete cascade,
  provider text not null check (provider in ('google', 'kakao', 'naver')),
  subject_hash member.hash not null unique,
  created_at timestamptz not null default now(),
  unique (member_id, provider)
);

-- 쿠키의 토큰은 저장하지 않고 SHA-256 값만 저장. 줄을 지우면 바로 로그아웃
create table member.sessions (
  token_hash member.hash primary key,
  member_id uuid not null references member.members on delete cascade,
  created_at timestamptz not null default now(),
  last_seen_at timestamptz not null default now(),
  expires_at timestamptz not null,
  -- 패스키로 다시 확인한 시각. 관리 기능에 필요
  strong_auth_at timestamptz
);
create index on member.sessions (member_id);

create table member.passkeys (
  credential_id bytea primary key,
  member_id uuid not null references member.members on delete cascade,
  public_key bytea not null,
  sign_count bigint not null default 0,
  created_at timestamptz not null default now()
);

-- ── 동의와 가입 확인 ─────────────────────────────────

create table member.consents (
  id bigint generated always as identity primary key,
  member_id uuid not null references member.members on delete cascade,
  kind text not null check (kind in ('privacy', 'overseas', 'newsletter')),
  notice_version text not null,
  agreed boolean not null,
  at timestamptz not null default now()
);
create index on member.consents (member_id, kind, id desc);

create table member.verify_links (
  token_hash member.hash primary key,
  applicant_id uuid not null references member.members on delete cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '14 days'
);
create index on member.verify_links (applicant_id);

-- 확인 이력. 회원이 탈퇴해도 보관 기간까지 남도록 외래 키로 묶지 않음
create table member.confirmations (
  id bigint generated always as identity primary key,
  applicant_id uuid not null,
  confirmer_id uuid not null,
  result text not null check (result in ('confirm', 'bootstrap', 'revoke')),
  qinghuaren_checked boolean not null default false,
  -- 확인 당시 이름과 화면에 표시된 정보. 탈퇴하면 지움
  applicant_snapshot_enc member.enc,
  confirmer_name_enc member.enc,
  at timestamptz not null default now(),
  -- 두 사람 중 한 명이라도 탈퇴한 시각. 이때부터 보관 기간 계산
  closed_at timestamptz,
  check (applicant_id <> confirmer_id or result = 'bootstrap')
);
create index on member.confirmations (applicant_id);
create index on member.confirmations (confirmer_id);

-- ── 관리 권한과 기록 ─────────────────────────────────

create table member.admin_roles (
  id bigint generated always as identity primary key,
  member_id uuid not null,
  -- membership: 가입·정지, dues: 회비, moderation: 글, privacy: 권한 부여와 기록 점검
  role text not null check (role in ('membership', 'dues', 'moderation', 'privacy')),
  granted_by uuid,
  granted_at timestamptz not null default now(),
  -- 임기. 최대 2년이며 지나면 저절로 권한이 없어짐
  expires_on date not null,
  revoked_by uuid,
  revoked_at timestamptz,
  check (expires_on <= (granted_at at time zone 'Asia/Seoul')::date + 731)
);
create index on member.admin_roles (member_id);

-- 관리자의 조회와 변경 기록. 이름 등 회원 정보는 적지 않음
create table member.access_log (
  id bigint generated always as identity primary key,
  actor_id uuid not null,
  subject_id uuid,
  action text not null,
  reason text,
  ip inet,
  at timestamptz not null default now()
);
create index on member.access_log (at);

-- 정지된 사람이 탈퇴한 뒤 바로 다시 가입하는 일을 막음
create table member.rejoin_blocks (
  hash member.hash primary key,
  until timestamptz not null
);

-- 백업을 복원한 뒤 다시 지워야 할 회원 번호. DB 밖에도 함께 보관
create table member.erasures (
  member_id uuid primary key,
  at timestamptz not null default now()
);

create table member.rate_limits (
  bucket text not null,
  key_hash member.hash not null,
  window_start timestamptz not null,
  hits int not null default 1,
  primary key (bucket, key_hash, window_start)
);

-- 이력은 고치거나 지울 수 없음. 탈퇴와 보관 기간 정리 함수만 예외
create function member.block_change() returns trigger
language plpgsql set search_path = '' as $$
begin
  if coalesce(current_setting('member.erasing', true), '') = 'on' then
    return case when tg_op = 'DELETE' then old else new end;
  end if;
  raise exception '이력은 고치거나 지울 수 없습니다' using errcode = '42501';
end $$;
create trigger keep before update or delete on member.confirmations for each row execute function member.block_change();
create trigger keep before update or delete on member.access_log for each row execute function member.block_change();
create trigger keep before update or delete on member.consents for each row execute function member.block_change();

-- ── 내부 함수 ────────────────────────────────────────

create function member.fail(msg text, code text) returns void
language plpgsql set search_path = '' as $$
begin raise exception '%', msg using errcode = code; end $$;

-- 토큰으로 회원을 찾음. 만료, 30일 미사용, 정지는 여기서 모두 막힘
create function member.actor(p_token member.hash) returns uuid
language plpgsql set search_path = '' as $$
declare v uuid;
begin
  update member.sessions s set last_seen_at = now()
  from member.members m
  where s.token_hash = p_token and m.id = s.member_id and m.status <> 'suspended'
    and s.expires_at > now() and s.last_seen_at > now() - interval '30 days'
  returning s.member_id into v;
  if v is null then perform member.fail('로그인이 필요합니다', '28000'); end if;
  return v;
end $$;

create function member.active_actor(p_token member.hash) returns uuid
language plpgsql set search_path = '' as $$
declare v uuid := member.actor(p_token);
begin
  if not exists (select 1 from member.members where id = v and status = 'active') then
    perform member.fail('가입을 마친 회원만 이용할 수 있습니다', '42501');
  end if;
  return v;
end $$;

-- 패스키로 최근에 확인했는지 검사
create function member.require_passkey(p_token member.hash, p_within interval) returns void
language plpgsql set search_path = '' as $$
begin
  if not exists (select 1 from member.sessions where token_hash = p_token and strong_auth_at > now() - p_within) then
    perform member.fail('패스키 확인이 필요합니다', '28000');
  end if;
end $$;

-- 관리자: 역할이 있고, 임기 안이며, 패스키를 2개 이상 등록하고 최근에 패스키로 확인한 경우
-- 확인 유효 시간은 15분. 권한 부여와 삭제를 맡는 개인정보 담당은 5분
create function member.admin_actor(p_token member.hash, p_role text) returns uuid
language plpgsql set search_path = '' as $$
declare v uuid := member.active_actor(p_token);
begin
  perform member.require_passkey(p_token, case when p_role = 'privacy' then interval '5 minutes' else interval '15 minutes' end);
  if (select count(*) from member.passkeys where member_id = v) < 2 then
    perform member.fail('예비 패스키를 등록해 주시기 바랍니다', '42501');
  end if;
  if not exists (
    select 1 from member.admin_roles where member_id = v and role = p_role and revoked_at is null
      and expires_on >= (now() at time zone 'Asia/Seoul')::date
  ) then perform member.fail('권한이 없습니다', '42501'); end if;
  return v;
end $$;

create function member.log(p_actor uuid, p_subject uuid, p_action text, p_reason text, p_ip inet) returns void
language sql set search_path = '' as $$
  insert into member.access_log (actor_id, subject_id, action, reason, ip)
  values (p_actor, p_subject, p_action, p_reason, p_ip)
$$;

-- 관리자의 패스키 등록과 삭제만 기록. 일반 회원은 기록하지 않음
create function member.log_passkey(p_member uuid, p_action text, p_ip inet) returns void
language sql set search_path = '' as $$
  insert into member.access_log (actor_id, subject_id, action, ip)
  select p_member, p_member, p_action, p_ip
  where exists (select 1 from member.admin_roles where member_id = p_member and revoked_at is null
    and expires_on >= (now() at time zone 'Asia/Seoul')::date)
$$;

create function member.require_reason(p_reason text) returns void
language plpgsql set search_path = '' as $$
begin
  if coalesce(btrim(p_reason), '') = '' then perform member.fail('사유를 입력해 주시기 바랍니다', '22023'); end if;
end $$;

-- 현재 유효한 확인: 확인한 사람마다 마지막 기록이 '확인'이고, 그 사람이 정지되지 않은 경우
create function member.valid_confirmations(p_applicant uuid)
returns table (confirmer_id uuid, qinghuaren_checked boolean)
language sql stable set search_path = '' as $$
  select c.confirmer_id, c.qinghuaren_checked
  from (
    select distinct on (x.confirmer_id) x.* from member.confirmations x
    where x.applicant_id = p_applicant order by x.confirmer_id, x.id desc
  ) c join member.members m on m.id = c.confirmer_id
  where c.result = 'confirm' and m.status = 'active'
$$;

-- 다른 회원과 학번이 같거나, 학번으로 비교할 수 없는데 학과와 연도가 같은 경우
create function member.is_duplicate_suspect(p_member uuid) returns boolean
language sql stable set search_path = '' as $$
  select exists (
    select 1
    from member.educations a
    join member.educations b on b.member_id <> a.member_id
    join member.members ma on ma.id = a.member_id
    join member.members mb on mb.id = b.member_id
    where a.member_id = p_member and mb.status in ('active', 'suspended') and (
      a.student_hash = b.student_hash
      or (a.cohort_hash = b.cohort_hash
          and (a.student_hash is null or b.student_hash is null)
          -- 두 사람 모두 본인확인을 마쳤다면 DI가 다르므로 서로 다른 사람
          and not (ma.identified_by = 'di' and mb.identified_by = 'di'))
    )
  )
$$;

-- 조건을 모두 갖추면 가입 완료. 동시에 확인해도 한 번만 처리되도록 순서대로 실행
create function member.try_activate(p_member uuid) returns text
language plpgsql set search_path = '' as $$
declare m member.members; n int; q boolean;
begin
  perform pg_advisory_xact_lock(hashtext('member.activate'));
  select * into m from member.members where id = p_member for update;
  if m.status <> 'applicant' then return m.status; end if;
  select count(*), coalesce(bool_or(v.qinghuaren_checked), false) into n, q from member.valid_confirmations(p_member) v;
  if n < 3 then return 'waiting'; end if;
  if not exists (select 1 from member.educations where member_id = p_member) then return 'waiting'; end if;
  if not q and exists (select 1 from member.educations where member_id = p_member and student_no_forgotten) then
    return 'qinghuaren_needed';
  end if;
  if m.duplicate_cleared_at is null and member.is_duplicate_suspect(p_member) then return 'review'; end if;
  update member.members set status = 'active', activated_at = now() where id = p_member;
  delete from member.verify_links where applicant_id = p_member;
  return 'active';
end $$;

-- 회원 정보를 지움. 확인 이력은 이름을 비우고 회원 번호와 시각만 남김
create function member.erase(p_member uuid) returns void
language plpgsql set search_path = '' as $$
begin
  perform set_config('member.erasing', 'on', true);
  insert into member.rejoin_blocks (hash, until)
    select h, now() + interval '1 year' from (
      select di_hash as h from member.members where id = p_member and status = 'suspended' and di_hash is not null
      union select l.subject_hash from member.logins l join member.members m on m.id = l.member_id
        where m.id = p_member and m.status = 'suspended'
      union select e.student_hash from member.educations e join member.members m on m.id = e.member_id
        where m.id = p_member and m.status = 'suspended' and e.student_hash is not null
    ) x on conflict (hash) do update set until = excluded.until;
  update member.confirmations set
    applicant_snapshot_enc = case when applicant_id = p_member then null else applicant_snapshot_enc end,
    confirmer_name_enc = case when confirmer_id = p_member then null else confirmer_name_enc end,
    closed_at = coalesce(closed_at, now())
  where applicant_id = p_member or confirmer_id = p_member;
  update member.admin_roles set revoked_at = now(), revoked_by = p_member where member_id = p_member and revoked_at is null;
  insert into member.erasures (member_id) values (p_member) on conflict do nothing;
  delete from member.members where id = p_member;
  perform set_config('member.erasing', 'off', true);
end $$;

-- 첫 회원과 첫 개인정보 담당 등록. 접속 계정에는 권한을 주지 않고 DB 관리자가 직접 실행
create function member.bootstrap(p_member uuid, p_by uuid, p_privacy_until date default null) returns void
language plpgsql set search_path = '' as $$
begin
  update member.members set status = 'active', activated_at = now() where id = p_member and status = 'applicant';
  if found then
    insert into member.confirmations (applicant_id, confirmer_id, result) values (p_member, p_by, 'bootstrap');
  end if;
  if p_privacy_until is not null then
    insert into member.admin_roles (member_id, role, granted_by, expires_on) values (p_member, 'privacy', p_by, p_privacy_until);
  end if;
end $$;

-- ── 로그인·가입 처리용 함수 (member_login 계정) ───────

create function member_api.hit(p_bucket text, p_key member.hash, p_max int, p_window interval) returns boolean
language plpgsql security definer set search_path = '' as $$
declare v int; w timestamptz := date_bin(p_window, now(), timestamptz '2026-01-01');
begin
  insert into member.rate_limits (bucket, key_hash, window_start) values (p_bucket, p_key, w)
  on conflict (bucket, key_hash, window_start) do update set hits = member.rate_limits.hits + 1
  returning hits into v;
  return v <= p_max;
end $$;

-- 로그인 제공자 확인이 끝난 뒤 호출. 가입한 적이 없거나 정지된 계정이면 null
create function member_api.login(p_subject member.hash, p_token member.hash) returns uuid
language plpgsql security definer set search_path = '' as $$
declare v uuid;
begin
  select l.member_id into v from member.logins l join member.members m on m.id = l.member_id
    where l.subject_hash = p_subject and m.status <> 'suspended';
  if v is not null then
    insert into member.sessions (token_hash, member_id, expires_at) values (p_token, v, now() + interval '90 days');
  end if;
  return v;
end $$;

create function member_api.register(
  p_provider text, p_subject member.hash, p_di member.hash, p_token member.hash,
  p_name member.enc, p_name_zh member.enc, p_email member.enc,
  p_notice text, p_overseas boolean, p_newsletter boolean, p_id uuid
) returns uuid
language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from member.rejoin_blocks where hash in (p_subject, p_di) and until > now()) then
    perform member.fail('가입할 수 없습니다', '42501');
  end if;
  -- 회원 번호는 암호화할 때 함께 묶이므로 API 서버가 먼저 만들어 전달
  insert into member.members (id, identified_by, di_hash)
    values (p_id, case when p_di is null then 'manual' else 'di' end, p_di);
  insert into member.profiles (member_id, name_enc, name_zh_enc, email_enc) values (p_id, p_name, p_name_zh, p_email);
  insert into member.logins (member_id, provider, subject_hash) values (p_id, p_provider, p_subject);
  insert into member.consents (member_id, kind, notice_version, agreed)
    values (p_id, 'privacy', p_notice, true), (p_id, 'overseas', p_notice, coalesce(p_overseas, false)),
           (p_id, 'newsletter', p_notice, coalesce(p_newsletter, false));
  insert into member.sessions (token_hash, member_id, expires_at) values (p_token, p_id, now() + interval '90 days');
  return p_id;
end $$;

-- 로그인한 상태에서 다른 로그인 수단 추가
create function member_api.link_login(p_token member.hash, p_provider text, p_subject member.hash) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.actor(p_token);
begin
  insert into member.logins (member_id, provider, subject_hash) values (v, p_provider, p_subject);
end $$;

-- 패스키 서명과 사용자 확인(지문, 얼굴, PIN) 여부는 API 서버가 검사하고, 통과한 경우에만 호출. 토큰도 새 값으로 교체
create function member_api.passkey_passed(p_token member.hash, p_new_token member.hash, p_credential bytea, p_count bigint) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.active_actor(p_token);
begin
  update member.passkeys set sign_count = p_count
    where credential_id = p_credential and member_id = v and (p_count > sign_count or (p_count = 0 and sign_count = 0));
  if not found then perform member.fail('패스키를 확인할 수 없습니다', '28000'); end if;
  update member.sessions set token_hash = p_new_token, strong_auth_at = now(), last_seen_at = now() where token_hash = p_token;
end $$;

create function member_api.passkey(p_token member.hash, p_credential bytea)
returns table (public_key bytea, sign_count bigint)
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.active_actor(p_token);
begin
  return query select k.public_key, k.sign_count from member.passkeys k where k.credential_id = p_credential and k.member_id = v;
end $$;

-- 두 번째 패스키부터는 기존 패스키로 확인한 상태에서만 등록
create function member_api.add_passkey(p_token member.hash, p_credential bytea, p_public_key bytea, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.active_actor(p_token);
begin
  if exists (select 1 from member.passkeys where member_id = v) then
    perform member.require_passkey(p_token, interval '5 minutes');
  end if;
  insert into member.passkeys (credential_id, member_id, public_key) values (p_credential, v, p_public_key);
  perform member.log_passkey(v, 'add_passkey', p_ip);
end $$;

create function member_api.my_passkeys(p_token member.hash) returns table (credential_id bytea, created_at timestamptz)
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.active_actor(p_token);
begin
  return query select k.credential_id, k.created_at from member.passkeys k where k.member_id = v order by k.created_at;
end $$;

-- 잃어버린 기기의 패스키 삭제. 다른 기기로 모두 로그아웃하고, 관리자는 새 패스키를 등록할 때까지 관리 기능 중지
-- 마지막 패스키는 지울 수 없음. 로그인 계정만 탈취한 사람이 새 패스키를 등록하는 일을 막음
create function member_api.remove_passkey(p_token member.hash, p_credential bytea, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.active_actor(p_token);
begin
  perform member.require_passkey(p_token, interval '5 minutes');
  perform 1 from member.members where id = v for update;
  if (select count(*) from member.passkeys where member_id = v) < 2 then
    perform member.fail('마지막 패스키는 지울 수 없습니다', '42501');
  end if;
  delete from member.passkeys where credential_id = p_credential and member_id = v;
  if not found then perform member.fail('패스키를 확인할 수 없습니다', '28000'); end if;
  delete from member.sessions where member_id = v and token_hash <> p_token;
  perform member.log_passkey(v, 'remove_passkey', p_ip);
end $$;

-- ── 회원용 함수 (member_app 계정). 첫 인자는 항상 로그인 토큰의 해시 ──

create function member_api.logout(p_token member.hash, p_everywhere boolean default false) returns void
language sql security definer set search_path = '' as $$
  delete from member.sessions s using member.sessions me
  where me.token_hash = p_token and (s.token_hash = p_token or (p_everywhere and s.member_id = me.member_id))
$$;

create function member_api.my_profile(p_token member.hash)
returns table (id uuid, status text, regular boolean, name_enc bytea, name_zh_enc bytea, email_enc bytea, educations jsonb, confirmed int)
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.actor(p_token);
begin
  return query select m.id, m.status, coalesce(m.dues_until >= (now() at time zone 'Asia/Seoul')::date, false),
    p.name_enc::bytea, p.name_zh_enc::bytea, p.email_enc::bytea,
    (select coalesce(jsonb_agg(jsonb_build_object('id', e.id, 'level', e.level, 'detail', encode(e.detail_enc, 'base64')) order by e.created_at), '[]')
       from member.educations e where e.member_id = m.id),
    (select count(*)::int from member.valid_confirmations(m.id))
  from member.members m join member.profiles p on p.member_id = m.id where m.id = v;
end $$;

create function member_api.update_contact(p_token member.hash, p_name_zh member.enc, p_email member.enc) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.actor(p_token);
begin
  update member.profiles set name_zh_enc = p_name_zh, email_enc = p_email, updated_at = now() where member_id = v;
end $$;

-- 확인을 받기 시작한 뒤에는 학력을 바꿀 수 없음. 확인한 내용과 실제 정보가 달라지는 일을 막음
create function member_api.add_education(
  p_token member.hash, p_id uuid, p_level text, p_detail member.enc,
  p_student member.hash, p_cohort member.hash, p_forgotten boolean
) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.actor(p_token);
begin
  if exists (select 1 from member.confirmations where applicant_id = v) then
    perform member.fail('확인을 받은 뒤에는 사무국에 정정을 요청해 주시기 바랍니다', '42501');
  end if;
  if exists (select 1 from member.rejoin_blocks where hash = p_student and until > now()) then
    perform member.fail('가입할 수 없습니다', '42501');
  end if;
  if (select count(*) from member.educations where member_id = v) >= 6 then
    perform member.fail('과정은 6개까지 등록할 수 있습니다', '22023');
  end if;
  insert into member.educations (id, member_id, level, detail_enc, student_hash, cohort_hash, student_no_forgotten)
    values (p_id, v, p_level, p_detail, p_student, p_cohort, p_forgotten);
end $$;

create function member_api.remove_education(p_token member.hash, p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.actor(p_token);
begin
  if exists (select 1 from member.confirmations where applicant_id = v) then
    perform member.fail('확인을 받은 뒤에는 사무국에 정정을 요청해 주시기 바랍니다', '42501');
  end if;
  delete from member.educations where id = p_id and member_id = v;
end $$;

create function member_api.set_newsletter(p_token member.hash, p_notice text, p_agreed boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.actor(p_token);
begin
  insert into member.consents (member_id, kind, notice_version, agreed) values (v, 'newsletter', p_notice, p_agreed);
end $$;

-- 새 링크를 만들면 이전 링크는 바로 사용할 수 없음. 받은 확인은 유지
create function member_api.create_link(p_token member.hash, p_link member.hash) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.actor(p_token);
begin
  if not exists (select 1 from member.members where id = v and status = 'applicant') then
    perform member.fail('이미 가입을 마쳤습니다', '42501');
  end if;
  if not exists (select 1 from member.educations where member_id = v) then
    perform member.fail('회원 정보를 먼저 입력해 주시기 바랍니다', '22023');
  end if;
  delete from member.verify_links where applicant_id = v;
  insert into member.verify_links (token_hash, applicant_id) values (p_link, v);
end $$;

-- 확인 화면. 학번이 들어 있는 암호문이므로 API 서버는 이름, 과정, 전공, 연도만 화면에 전달
create function member_api.applicant(p_token member.hash, p_link member.hash)
returns table (id uuid, name_enc bytea, name_zh_enc bytea, educations jsonb, qinghuaren_needed boolean)
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.active_actor(p_token);
begin
  return query select m.id, p.name_enc::bytea, p.name_zh_enc::bytea,
    (select jsonb_agg(jsonb_build_object('id', e.id, 'level', e.level, 'detail', encode(e.detail_enc, 'base64')) order by e.created_at)
       from member.educations e where e.member_id = m.id),
    exists (select 1 from member.educations e where e.member_id = m.id and e.student_no_forgotten)
  from member.verify_links k join member.members m on m.id = k.applicant_id join member.profiles p on p.member_id = m.id
  where k.token_hash = p_link and k.expires_at > now() and m.status = 'applicant' and m.id <> v;
end $$;

create function member_api.confirm(
  p_token member.hash, p_link member.hash, p_qinghuaren boolean, p_snapshot member.enc, p_my_name member.enc
) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.active_actor(p_token); a uuid;
begin
  select k.applicant_id into a from member.verify_links k join member.members m on m.id = k.applicant_id
    where k.token_hash = p_link and k.expires_at > now() and m.status = 'applicant';
  if a is null or a = v then perform member.fail('확인할 수 없는 링크입니다', '42501'); end if;
  if not exists (select 1 from member.valid_confirmations(a) c where c.confirmer_id = v
                 and (c.qinghuaren_checked or not coalesce(p_qinghuaren, false))) then
    insert into member.confirmations (applicant_id, confirmer_id, result, qinghuaren_checked, applicant_snapshot_enc, confirmer_name_enc)
      values (a, v, 'confirm', coalesce(p_qinghuaren, false), p_snapshot, p_my_name);
  end if;
  perform member.try_activate(a);
end $$;

create function member_api.withdraw(p_token member.hash) returns void
language plpgsql security definer set search_path = '' as $$
begin perform member.erase(member.actor(p_token)); end $$;

-- ── 관리자용 함수 (member_app 계정). 조회도 사유와 함께 기록 ──

-- 한 번에 한 명만 조회. 명단 전체를 내려받는 함수는 만들지 않음
create function member_api.admin_view(p_token member.hash, p_member uuid, p_reason text, p_ip inet)
returns table (status text, dues_until date, name_enc bytea, name_zh_enc bytea, email_enc bytea, educations jsonb)
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'membership');
begin
  perform member.require_reason(p_reason);
  if (select count(*) from member.access_log where actor_id = v and action = 'view' and access_log.at > now() - interval '1 day') >= 50 then
    perform member.fail('하루 조회 한도를 넘었습니다', '42501');
  end if;
  perform member.log(v, p_member, 'view', p_reason, p_ip);
  return query select m.status, m.dues_until, p.name_enc::bytea, p.name_zh_enc::bytea, p.email_enc::bytea,
    (select jsonb_agg(jsonb_build_object('id', e.id, 'level', e.level, 'detail', encode(e.detail_enc, 'base64')))
       from member.educations e where e.member_id = m.id)
  from member.members m join member.profiles p on p.member_id = m.id where m.id = p_member;
end $$;

-- 처리할 신청 목록. 회원 번호와 상태만 제공
create function member_api.admin_reviews(p_token member.hash, p_ip inet) returns table (id uuid, created_at timestamptz)
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'membership');
begin
  perform member.log(v, null, 'list_reviews', null, p_ip);
  return query select m.id, m.created_at from member.members m
    where m.status = 'applicant' and m.duplicate_cleared_at is null and member.is_duplicate_suspect(m.id)
      and (select count(*) from member.valid_confirmations(m.id)) >= 3;
end $$;

create function member_api.admin_clear_duplicate(p_token member.hash, p_member uuid, p_reason text, p_ip inet) returns text
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'membership');
begin
  perform member.require_reason(p_reason);
  if v = p_member then perform member.fail('본인은 처리할 수 없습니다', '42501'); end if;
  update member.members set duplicate_cleared_at = now() where id = p_member and status = 'applicant';
  perform member.log(v, p_member, 'clear_duplicate', p_reason, p_ip);
  return member.try_activate(p_member);
end $$;

create function member_api.admin_suspend(p_token member.hash, p_member uuid, p_code text, p_reason text, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'membership');
begin
  perform member.require_reason(p_reason);
  if v = p_member then perform member.fail('본인은 처리할 수 없습니다', '42501'); end if;
  update member.members set status = 'suspended', suspended_at = now(), suspended_reason = p_code where id = p_member and status <> 'suspended';
  delete from member.sessions where member_id = p_member;
  delete from member.verify_links where applicant_id = p_member;
  perform member.log(v, p_member, 'suspend', p_reason, p_ip);
end $$;

create function member_api.admin_restore(p_token member.hash, p_member uuid, p_reason text, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'membership');
begin
  perform member.require_reason(p_reason);
  if v = p_member then perform member.fail('본인은 처리할 수 없습니다', '42501'); end if;
  update member.members set status = case when activated_at is null then 'applicant' else 'active' end,
    suspended_at = null, suspended_reason = null where id = p_member and status = 'suspended';
  perform member.log(v, p_member, 'restore', p_reason, p_ip);
end $$;

create function member_api.admin_history(p_token member.hash, p_member uuid, p_reason text, p_ip inet)
returns table (applicant_id uuid, confirmer_id uuid, result text, qinghuaren_checked boolean, applicant_snapshot_enc bytea, confirmer_name_enc bytea, at timestamptz)
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'membership');
begin
  perform member.require_reason(p_reason);
  perform member.log(v, p_member, 'history', p_reason, p_ip);
  return query select c.applicant_id, c.confirmer_id, c.result, c.qinghuaren_checked,
      c.applicant_snapshot_enc::bytea, c.confirmer_name_enc::bytea, c.at
    from member.confirmations c where c.applicant_id = p_member or c.confirmer_id = p_member order by c.id;
end $$;

create function member_api.admin_revoke_confirmation(p_token member.hash, p_applicant uuid, p_confirmer uuid, p_reason text, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'membership');
begin
  perform member.require_reason(p_reason);
  insert into member.confirmations (applicant_id, confirmer_id, result) values (p_applicant, p_confirmer, 'revoke');
  perform member.log(v, p_applicant, 'revoke_confirmation', p_reason, p_ip);
end $$;

create function member_api.admin_set_dues(p_token member.hash, p_member uuid, p_until date, p_reason text, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'dues');
begin
  perform member.require_reason(p_reason);
  update member.members set dues_until = p_until where id = p_member and status = 'active';
  perform member.log(v, p_member, 'set_dues', p_reason, p_ip);
end $$;

-- 권한 부여는 개인정보 담당만 가능하고 본인에게는 줄 수 없음. 패스키를 2개 이상 등록한 회원만 대상
create function member_api.admin_grant(p_token member.hash, p_member uuid, p_role text, p_expires date, p_reason text, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'privacy');
begin
  perform member.require_reason(p_reason);
  if v = p_member then perform member.fail('본인에게는 권한을 줄 수 없습니다', '42501'); end if;
  if (select count(*) from member.passkeys k join member.members m on m.id = k.member_id where m.id = p_member and m.status = 'active') < 2 then
    perform member.fail('패스키를 2개 이상 등록한 회원에게만 권한을 줄 수 있습니다', '42501');
  end if;
  insert into member.admin_roles (member_id, role, granted_by, expires_on) values (p_member, p_role, v, p_expires);
  perform member.log(v, p_member, 'grant_' || p_role, p_reason, p_ip);
end $$;

create function member_api.admin_revoke(p_token member.hash, p_member uuid, p_role text, p_reason text, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'privacy');
begin
  perform member.require_reason(p_reason);
  update member.admin_roles set revoked_at = now(), revoked_by = v where member_id = p_member and role = p_role and revoked_at is null;
  perform member.log(v, p_member, 'revoke_' || p_role, p_reason, p_ip);
end $$;

-- 패스키를 잃어버린 관리자. 권한과 로그인도 함께 끊고, 패스키를 다시 등록한 뒤 권한을 새로 부여
create function member_api.admin_reset_passkeys(p_token member.hash, p_member uuid, p_reason text, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'privacy');
begin
  perform member.require_reason(p_reason);
  if v = p_member then perform member.fail('본인은 처리할 수 없습니다', '42501'); end if;
  delete from member.passkeys where member_id = p_member;
  delete from member.sessions where member_id = p_member;
  update member.admin_roles set revoked_at = now(), revoked_by = v where member_id = p_member and revoked_at is null;
  perform member.log(v, p_member, 'reset_passkeys', p_reason, p_ip);
end $$;

-- 로그인할 수 없거나 정지된 회원이 삭제를 요청한 경우
create function member_api.admin_erase(p_token member.hash, p_member uuid, p_reason text, p_ip inet) returns void
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'privacy');
begin
  perform member.require_reason(p_reason);
  if v = p_member then perform member.fail('본인은 처리할 수 없습니다', '42501'); end if;
  perform member.erase(p_member);
  perform member.log(v, p_member, 'erase', p_reason, p_ip);
end $$;

create function member_api.admin_log(p_token member.hash, p_from timestamptz, p_ip inet) returns setof member.access_log
language plpgsql security definer set search_path = '' as $$
declare v uuid := member.admin_actor(p_token, 'privacy');
begin
  perform member.log(v, null, 'read_log', null, p_ip);
  return query select * from member.access_log l where l.at >= p_from order by l.id;
end $$;

-- ── 매일 정리 (member_job 계정) ───────────────────────

create function member_api.purge() returns void
language plpgsql security definer set search_path = '' as $$
declare r record;
begin
  delete from member.sessions where expires_at <= now() or last_seen_at <= now() - interval '30 days';
  delete from member.verify_links where expires_at <= now();
  delete from member.rejoin_blocks where until <= now();
  delete from member.rate_limits where window_start < now() - interval '2 days';
  -- 90일 동안 끝나지 않은 신청. 사무국 확인을 기다리는 신청은 제외
  for r in select id from member.members m where m.status = 'applicant' and m.created_at < now() - interval '90 days'
    and (select count(*) from member.valid_confirmations(m.id)) < 3 loop
    perform member.erase(r.id);
  end loop;
  perform set_config('member.erasing', 'on', true);
  delete from member.confirmations where closed_at < now() - interval '1 year';
  delete from member.access_log where at < now() - interval '2 years';
  perform set_config('member.erasing', 'off', true);
  -- 권한 부여와 말소 기록은 3년 이상 보관
  delete from member.admin_roles where coalesce(revoked_at, expires_on::timestamptz) < now() - interval '3 years 1 month';
  delete from member.erasures where at < now() - interval '1 year';
end $$;

-- ── 권한 ─────────────────────────────────────────────

-- 비밀번호는 만들 때 따로 지정하고 여기에 적지 않음
create role member_login nologin;
create role member_app nologin;
create role member_job nologin;

do $$
declare t text;
begin
  for t in select tablename from pg_tables where schemaname = 'member' loop
    execute format('alter table member.%I enable row level security', t);
  end loop;
end $$;

revoke all on schema member, member_api from public;
revoke execute on all functions in schema member, member_api from public;
grant usage on schema member_api to member_login, member_app, member_job;
-- member 스키마는 인자 형식(hash, enc)을 쓰기 위한 접근만 허용하고 표와 함수 권한은 주지 않음
grant usage on schema member to member_login, member_app;

grant execute on function
  member_api.hit, member_api.login, member_api.register, member_api.passkey,
  member_api.passkey_passed, member_api.add_passkey, member_api.my_passkeys, member_api.remove_passkey,
  member_api.link_login to member_login;
grant execute on function member_api.purge to member_job;
grant execute on function
  member_api.hit, member_api.logout, member_api.my_profile, member_api.update_contact, member_api.add_education, member_api.remove_education,
  member_api.set_newsletter, member_api.create_link, member_api.applicant, member_api.confirm, member_api.withdraw,
  member_api.admin_view, member_api.admin_reviews, member_api.admin_clear_duplicate, member_api.admin_suspend,
  member_api.admin_restore, member_api.admin_history, member_api.admin_revoke_confirmation, member_api.admin_set_dues,
  member_api.admin_grant, member_api.admin_revoke, member_api.admin_reset_passkeys, member_api.admin_erase,
  member_api.admin_log to member_app;
