-- Reklam tabloları için işletme bazlı RLS politikaları
-- Her işletmenin kendi Supabase SQL Editor'unda çalıştırın.

create table if not exists public.advertisements (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null,
  title text not null,
  active boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.advertisement_images (
  id uuid primary key default gen_random_uuid(),
  business_id uuid not null,
  advertisement_id uuid not null,
  storage_path text not null,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

alter table public.advertisements enable row level security;
alter table public.advertisement_images enable row level security;

create or replace function public.is_advertisement_admin(p_business_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.role = 'admin'
      and p.business_id = p_business_id
  );
$$;

revoke all on function public.is_advertisement_admin(uuid) from public;
grant execute on function public.is_advertisement_admin(uuid) to authenticated;

grant usage on schema public to anon, authenticated;

-- Admin oturumu ve ürün/ürün görseli işlemleri için temel tablo yetkileri.
do $$
begin
  if to_regclass('public.profiles') is not null then
    alter table public.profiles enable row level security;
    drop policy if exists "profiles_self_admin_select" on public.profiles;
    create policy "profiles_self_admin_select"
      on public.profiles
      for select
      to authenticated
      using (id = auth.uid());
    grant select on public.profiles to authenticated;
  end if;

  if to_regclass('public.products') is not null then
    alter table public.products enable row level security;
    drop policy if exists "products_public_read" on public.products;
    create policy "products_public_read"
      on public.products for select to anon, authenticated
      using (true);
    drop policy if exists "products_admin_insert" on public.products;
    create policy "products_admin_insert"
      on public.products for insert to authenticated
      with check (public.is_advertisement_admin(business_id));
    drop policy if exists "products_admin_update" on public.products;
    create policy "products_admin_update"
      on public.products for update to authenticated
      using (public.is_advertisement_admin(business_id))
      with check (public.is_advertisement_admin(business_id));
    drop policy if exists "products_admin_delete" on public.products;
    create policy "products_admin_delete"
      on public.products for delete to authenticated
      using (public.is_advertisement_admin(business_id));
    grant select on public.products to anon, authenticated;
    grant insert, update, delete on public.products to authenticated;
  end if;

  if to_regclass('public.product_images') is not null then
    alter table public.product_images enable row level security;
    drop policy if exists "product_images_public_read" on public.product_images;
    create policy "product_images_public_read"
      on public.product_images for select to anon, authenticated
      using (true);
    drop policy if exists "product_images_admin_insert" on public.product_images;
    create policy "product_images_admin_insert"
      on public.product_images for insert to authenticated
      with check (public.is_advertisement_admin(business_id));
    drop policy if exists "product_images_admin_update" on public.product_images;
    create policy "product_images_admin_update"
      on public.product_images for update to authenticated
      using (public.is_advertisement_admin(business_id))
      with check (public.is_advertisement_admin(business_id));
    drop policy if exists "product_images_admin_delete" on public.product_images;
    create policy "product_images_admin_delete"
      on public.product_images for delete to authenticated
      using (public.is_advertisement_admin(business_id));
    grant select on public.product_images to anon, authenticated;
    grant insert, update, delete on public.product_images to authenticated;
  end if;

  if to_regclass('public.product_variants') is not null then
    alter table public.product_variants enable row level security;
    drop policy if exists "product_variants_public_read" on public.product_variants;
    create policy "product_variants_public_read"
      on public.product_variants for select to anon, authenticated
      using (true);
    drop policy if exists "product_variants_admin_insert" on public.product_variants;
    create policy "product_variants_admin_insert"
      on public.product_variants for insert to authenticated
      with check (
        exists (
          select 1 from public.products p
          where p.id::text = product_variants.product_id::text
            and public.is_advertisement_admin(p.business_id)
        )
      );
    drop policy if exists "product_variants_admin_update" on public.product_variants;
    create policy "product_variants_admin_update"
      on public.product_variants for update to authenticated
      using (
        exists (
          select 1 from public.products p
          where p.id::text = product_variants.product_id::text
            and public.is_advertisement_admin(p.business_id)
        )
      )
      with check (
        exists (
          select 1 from public.products p
          where p.id::text = product_variants.product_id::text
            and public.is_advertisement_admin(p.business_id)
        )
      );
    drop policy if exists "product_variants_admin_delete" on public.product_variants;
    create policy "product_variants_admin_delete"
      on public.product_variants for delete to authenticated
      using (
        exists (
          select 1 from public.products p
          where p.id::text = product_variants.product_id::text
            and public.is_advertisement_admin(p.business_id)
        )
      );
    grant select on public.product_variants to anon, authenticated;
    grant insert, update, delete on public.product_variants to authenticated;
  end if;
end $$;

drop policy if exists "advertisements_public_read" on public.advertisements;
create policy "advertisements_public_read"
  on public.advertisements
  for select
  to anon, authenticated
  using (active = true);

drop policy if exists "advertisements_admin_select" on public.advertisements;
create policy "advertisements_admin_select"
  on public.advertisements
  for select
  to authenticated
  using (public.is_advertisement_admin(business_id));

drop policy if exists "advertisements_admin_insert" on public.advertisements;
create policy "advertisements_admin_insert"
  on public.advertisements
  for insert
  to authenticated
  with check (public.is_advertisement_admin(business_id));

drop policy if exists "advertisements_admin_update" on public.advertisements;
create policy "advertisements_admin_update"
  on public.advertisements
  for update
  to authenticated
  using (public.is_advertisement_admin(business_id))
  with check (public.is_advertisement_admin(business_id));

drop policy if exists "advertisements_admin_delete" on public.advertisements;
create policy "advertisements_admin_delete"
  on public.advertisements
  for delete
  to authenticated
  using (public.is_advertisement_admin(business_id));

drop policy if exists "advertisement_images_public_read" on public.advertisement_images;
create policy "advertisement_images_public_read"
  on public.advertisement_images
  for select
  to anon, authenticated
  using (
    exists (
      select 1
      from public.advertisements a
      where a.id = advertisement_id
        and a.business_id = advertisement_images.business_id
        and a.active = true
    )
  );

drop policy if exists "advertisement_images_admin_select" on public.advertisement_images;
create policy "advertisement_images_admin_select"
  on public.advertisement_images
  for select
  to authenticated
  using (public.is_advertisement_admin(business_id));

drop policy if exists "advertisement_images_admin_insert" on public.advertisement_images;
create policy "advertisement_images_admin_insert"
  on public.advertisement_images
  for insert
  to authenticated
  with check (
    public.is_advertisement_admin(business_id)
    and exists (
      select 1
      from public.advertisements a
      where a.id = advertisement_id
        and a.business_id = advertisement_images.business_id
    )
  );

drop policy if exists "advertisement_images_admin_update" on public.advertisement_images;
create policy "advertisement_images_admin_update"
  on public.advertisement_images
  for update
  to authenticated
  using (public.is_advertisement_admin(business_id))
  with check (public.is_advertisement_admin(business_id));

drop policy if exists "advertisement_images_admin_delete" on public.advertisement_images;
create policy "advertisement_images_admin_delete"
  on public.advertisement_images
  for delete
  to authenticated
  using (public.is_advertisement_admin(business_id));

grant select on public.advertisements to anon, authenticated;
grant insert, update, delete on public.advertisements to authenticated;
grant select on public.advertisement_images to anon, authenticated;
grant insert, update, delete on public.advertisement_images to authenticated;

notify pgrst, 'reload schema';
