-- Ultra POS — جدول الزبائن المسجّلين من صفحة الويب.
-- شغّل هذا الملف مرة واحدة في Supabase: SQL Editor ← New query ← الصق ← Run.
--
-- الحماية (Row Level Security):
--   • الزوار (المفتاح العام anon) يستطيعون الإضافة فقط — لا قراءة ولا تعديل ولا حذف.
--   • القراءة والتعديل للمدير المسجّل الدخول فقط، وبريده مكتوب في الجدول admins أدناه.

create table if not exists public.leads (
  id          bigint generated always as identity primary key,
  first_name  text not null check (char_length(trim(first_name)) between 2 and 60),
  last_name   text not null check (char_length(trim(last_name)) between 2 and 60),
  -- رقم جزائري: 05 / 06 / 07 + 8 أرقام (يُحفظ بعد إزالة المسافات)
  phone       text not null check (phone ~ '^0[567][0-9]{8}$'),
  wilaya      text check (wilaya is null or char_length(wilaya) <= 40),
  business    text check (business is null or char_length(business) <= 60),
  status      text not null default 'new' check (status in ('new', 'contacted', 'activated', 'not_interested')),
  notes       text check (notes is null or char_length(notes) <= 1000),
  source      text check (source is null or char_length(source) <= 80),
  created_at  timestamptz not null default now(),
  constraint leads_phone_unique unique (phone)
);

create index if not exists leads_created_at_idx on public.leads (created_at desc);

-- من يحق له رؤية الزبائن (لوحة التحكم)
create table if not exists public.admins (
  email text primary key
);

-- ⚠ ضع بريدك هنا (نفس البريد الذي تنشئ به حساب المدير في Authentication ← Users)
insert into public.admins (email) values ('YOUR-EMAIL@example.com') on conflict do nothing;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins a where a.email = (auth.jwt() ->> 'email'));
$$;

alter table public.leads enable row level security;
alter table public.admins enable row level security;

drop policy if exists "visitors can register" on public.leads;
create policy "visitors can register" on public.leads
  for insert to anon, authenticated
  with check (status = 'new' and notes is null);

drop policy if exists "admins read leads" on public.leads;
create policy "admins read leads" on public.leads
  for select to authenticated using (public.is_admin());

drop policy if exists "admins update leads" on public.leads;
create policy "admins update leads" on public.leads
  for update to authenticated using (public.is_admin()) with check (public.is_admin());

drop policy if exists "admins delete leads" on public.leads;
create policy "admins delete leads" on public.leads
  for delete to authenticated using (public.is_admin());

-- الجدول admins لا يُقرأ من المتصفح أبداً (لا سياسة = لا وصول)، والدالة is_admin تقرؤه بصلاحية المالك.
revoke all on public.admins from anon, authenticated;
grant insert on public.leads to anon;
grant select, insert, update, delete on public.leads to authenticated;
