-- Ultra POS — تتبّع التحميل (شغّله مرة واحدة بعد schema.sql): SQL Editor ← New query ← الصق ← Run.
--
-- كل مسجّل يأخذ رمزاً عشوائياً (token) يُحفظ في متصفحه. عند الضغط على «تحميل» يرسل الرمز فيُسجَّل
-- وقت التحميل الأول لكل من البرنامج والتطبيق. الزائر لا يقرأ أي بيانات: الدالتان فقط.

alter table public.leads
  add column if not exists token uuid not null default gen_random_uuid(),
  add column if not exists downloaded_windows_at timestamptz,
  add column if not exists downloaded_android_at timestamptz,
  add column if not exists download_count int not null default 0;

create unique index if not exists leads_token_idx on public.leads (token);

-- التسجيل: يُرجع رمز الزائر. الرقم المسجّل مسبقاً يأخذ رمزه القديم (فلا يتكرر الزبون) وتُحدَّث بياناته الاختيارية.
create or replace function public.register_lead(
  p_first text, p_last text, p_phone text, p_wilaya text default null, p_business text default null, p_source text default null
) returns uuid
language plpgsql security definer set search_path = public as $$
declare t uuid;
begin
  insert into public.leads (first_name, last_name, phone, wilaya, business, source)
  values (trim(p_first), trim(p_last), p_phone, nullif(trim(coalesce(p_wilaya, '')), ''), nullif(p_business, ''), left(p_source, 80))
  on conflict (phone) do update
    set wilaya = coalesce(excluded.wilaya, leads.wilaya),
        business = coalesce(excluded.business, leads.business)
  returning token into t;
  return t;
end $$;

-- التحميل: kind = 'windows' أو 'android'. يحفظ أول وقت تحميل ويعدّ مرات التحميل.
create or replace function public.mark_download(p_token uuid, p_kind text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_kind not in ('windows', 'android') then raise exception 'bad kind'; end if;
  update public.leads set
    downloaded_windows_at = case when p_kind = 'windows' then coalesce(downloaded_windows_at, now()) else downloaded_windows_at end,
    downloaded_android_at = case when p_kind = 'android' then coalesce(downloaded_android_at, now()) else downloaded_android_at end,
    download_count = least(download_count + 1, 1000)
  where token = p_token;
end $$;

revoke all on function public.register_lead(text, text, text, text, text, text) from public;
revoke all on function public.mark_download(uuid, text) from public;
grant execute on function public.register_lead(text, text, text, text, text, text) to anon, authenticated;
grant execute on function public.mark_download(uuid, text) to anon, authenticated;
