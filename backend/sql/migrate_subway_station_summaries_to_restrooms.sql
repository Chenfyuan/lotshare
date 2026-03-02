INSERT INTO subway_station_restrooms (
  station_id,
  zone_tag,
  location_desc,
  note,
  feature_tags,
  is_available,
  created_at,
  updated_at
)
SELECT
  s.id,
  NULL,
  s.restroom_location,
  NULL,
  NULL,
  TRUE,
  NOW(),
  NOW()
FROM subway_stations s
LEFT JOIN subway_station_restrooms r
  ON r.station_id = s.id
 AND r.location_desc = s.restroom_location
WHERE s.has_restroom = TRUE
  AND s.restroom_location IS NOT NULL
  AND TRIM(s.restroom_location) <> ''
  AND r.id IS NULL;
