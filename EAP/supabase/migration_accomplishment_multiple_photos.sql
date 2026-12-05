-- Run this once in Supabase SQL Editor before using multiple achievement photos.
alter table public.accomplishments
  add column if not exists image_urls text[] not null default '{}',
  add column if not exists storage_paths text[] not null default '{}';

-- Preserve existing single-picture accomplishments as one-item galleries.
update public.accomplishments
set image_urls = array[image_url]
where coalesce(cardinality(image_urls), 0) = 0 and image_url is not null;

update public.accomplishments
set storage_paths = array[storage_path]
where coalesce(cardinality(storage_paths), 0) = 0 and storage_path is not null;
