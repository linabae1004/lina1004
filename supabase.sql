-- =========================================================
-- 연제 일꽃 홈페이지 - Supabase 표 만들기
-- Supabase 대시보드 > SQL Editor 에 통째로 붙여 넣고 Run 하세요.
-- =========================================================

-- 1. 수강 신청 (기능 1: 등원 시간 맞춤 수강 신청)
create table if not exists public.enrollments (
  id              bigint generated always as identity primary key,
  created_at      timestamptz not null default now(),
  name            text not null check (char_length(name) between 1 and 30),
  phone           text not null check (char_length(phone) between 9 and 20),
  dong            text not null,                      -- 거주 동 (연산동, 거제동 등)
  child_stage     text not null,                      -- 자녀 연령 (영유아 / 초등 저학년 / 초등 고학년)
  class_slot      text not null,                      -- 희망 반 (월수금 오전반 / 화목 오전반)
  digital_level   text not null,                      -- 디지털 역량 (처음이에요 / 기초 / 활용 가능)
  motivation      text check (char_length(motivation) <= 500),
  privacy_agreed  boolean not null default false check (privacy_agreed),
  status          text not null default '접수'        -- 접수 / 상담완료 / 선발 / 대기
);

-- 2. 나의 배움 기록장 (기능 2: 수업 결과물·시범 강의 모음)
create table if not exists public.learning_records (
  id           bigint generated always as identity primary key,
  created_at   timestamptz not null default now(),
  author_name  text not null check (char_length(author_name) between 1 and 20),  -- 이름 또는 별명
  cohort       text,                                  -- 기수 (예: 1기)
  record_type  text not null,                         -- 수업 결과물 / 시범 강의 / 배움 소감
  title        text not null check (char_length(title) between 1 and 60),
  content      text not null check (char_length(content) between 1 and 1000),
  link_url     text check (link_url is null or link_url ~* '^https?://'),
  is_public    boolean not null default true
);

-- 3. 일꽃 강사 연결 (기능 3: 기관의 강의 요청)
create table if not exists public.lecture_requests (
  id               bigint generated always as identity primary key,
  created_at       timestamptz not null default now(),
  org_name         text not null check (char_length(org_name) between 1 and 60),   -- 기관명
  contact_name     text not null check (char_length(contact_name) between 1 and 30),
  phone            text not null check (char_length(phone) between 9 and 20),
  email            text,
  learner_group    text not null,                     -- 어르신 / 초등학생 / 주민 일반 / 기타
  topic            text not null,                     -- 강의 주제 (생성형 AI 기초, 스마트폰 활용 등)
  preferred_date   text,                              -- 희망 일정 (자유 입력)
  headcount        int check (headcount is null or headcount between 1 and 500),
  message          text check (char_length(message) <= 1000),
  privacy_agreed   boolean not null default false check (privacy_agreed),
  status           text not null default '접수'       -- 접수 / 강사 배정 / 완료
);

-- =========================================================
-- 보안 (RLS): 홈페이지 방문자(anon)는
--   · 신청서·요청서는 "쓰기"만 가능 (남의 연락처는 못 봄)
--   · 배움 기록장은 공개된 글만 "읽기" 가능
-- 신청 내역 확인은 Supabase 대시보드(Table Editor)에서 하세요.
-- =========================================================
alter table public.enrollments      enable row level security;
alter table public.learning_records enable row level security;
alter table public.lecture_requests enable row level security;

drop policy if exists "누구나 수강 신청" on public.enrollments;
create policy "누구나 수강 신청" on public.enrollments
  for insert to anon, authenticated with check (privacy_agreed = true and status = '접수');

drop policy if exists "누구나 기록 작성" on public.learning_records;
create policy "누구나 기록 작성" on public.learning_records
  for insert to anon, authenticated with check (true);

drop policy if exists "공개 기록 읽기" on public.learning_records;
create policy "공개 기록 읽기" on public.learning_records
  for select to anon, authenticated using (is_public = true);

drop policy if exists "누구나 강의 요청" on public.lecture_requests;
create policy "누구나 강의 요청" on public.lecture_requests
  for insert to anon, authenticated with check (privacy_agreed = true and status = '접수');

-- 테이블 권한 (Supabase 기본값과 같지만 확실히 해 둠)
grant insert on public.enrollments, public.lecture_requests to anon, authenticated;
grant select, insert on public.learning_records to anon, authenticated;

-- 예시 기록 2개 (원하지 않으면 지우고 실행)
insert into public.learning_records (author_name, cohort, record_type, title, content)
values
  ('예시 · 꽃봉오리', '1기', '배움 소감', '아이 등원 후 3시간, 저를 위한 시간', '처음엔 AI라는 말이 어려웠는데, 매주 하나씩 따라 하다 보니 이제 아이 숙제 안내문도 AI로 정리해요.'),
  ('예시 · 해바라기', '1기', '시범 강의', '어르신을 위한 AI 음성비서 수업안', '경로당 어르신 대상 40분 수업안을 만들고 동기들 앞에서 시범 강의를 했어요.');
