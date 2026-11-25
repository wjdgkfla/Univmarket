-- Apartment subleases: a 'Sublease' category plus the lease facts a renter
-- needs to decide (dates, bedrooms, furnished). price is the monthly rent and
-- pickup_custom holds the apartment or complex name.
alter table public.listings
  add column lease_start date,
  add column lease_end date,
  add column bedrooms smallint,
  add column furnished boolean not null default false,
  add constraint listings_lease_dates_ordered
    check (lease_start is null or lease_end is null or lease_end > lease_start),
  add constraint listings_bedrooms_range
    check (bedrooms is null or bedrooms between 0 and 6),
  -- Lease facts belong to subleases only, and a sublease needs both dates.
  add constraint listings_lease_only_for_sublease
    check (
      (category = 'Sublease' and lease_start is not null and lease_end is not null)
      or (category <> 'Sublease' and lease_start is null and lease_end is null
          and bedrooms is null and furnished = false)
    ),
  drop constraint listings_category_known,
  add constraint listings_category_known
    check (category in ('Textbooks','Electronics','Furniture','Bikes','Dorm','Apparel','Bags','Sublease','Other','other'));

grant update(lease_start, lease_end, bedrooms, furnished) on public.listings to authenticated;
-- Re-grant insert with the lease columns added to the column list.
revoke insert on public.listings from authenticated;
grant insert(seller_id,university_id,campus_id,pickup_zone_id,pickup_custom,title,description,price,category,condition,
 listing_kind,accepts_trades,image_urls,cover_image_url,tags,course_code,professor_name,edition,bundle_notes,
 lease_start,lease_end,bedrooms,furnished)
 on public.listings to authenticated;

notify pgrst, 'reload schema';
