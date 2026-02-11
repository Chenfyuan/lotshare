-- Guangzhou Metro lines (as listed on the Guangzhou network map, 2026-02-06)
-- Inserts city "GZ" if missing, then upserts metro lines.

INSERT INTO cities (code, name, country_code)
VALUES ('GZ', '广州', 'CN')
ON DUPLICATE KEY UPDATE name = VALUES(name), country_code = VALUES(country_code);

-- Use a variable for the city id.
SET @city_id := (SELECT id FROM cities WHERE code = 'GZ' LIMIT 1);

INSERT INTO subway_lines (city_id, code, name, color_hex) VALUES
  (@city_id, '1',  '1号线',  NULL),
  (@city_id, '2',  '2号线',  NULL),
  (@city_id, '3',  '3号线',  NULL),
  (@city_id, '4',  '4号线',  NULL),
  (@city_id, '5',  '5号线',  NULL),
  (@city_id, '6',  '6号线',  NULL),
  (@city_id, '7',  '7号线',  NULL),
  (@city_id, '8',  '8号线',  NULL),
  (@city_id, '9',  '9号线',  NULL),
  (@city_id, '10', '10号线', NULL),
  (@city_id, '11', '11号线', NULL),
  (@city_id, '12', '12号线', NULL),
  (@city_id, '13', '13号线', NULL),
  (@city_id, '14', '14号线', NULL),
  (@city_id, '18', '18号线', NULL),
  (@city_id, '21', '21号线', NULL),
  (@city_id, '22', '22号线', NULL),
  (@city_id, 'APM','APM线', NULL),
  (@city_id, 'GF', '广佛线', NULL)
ON DUPLICATE KEY UPDATE
  name = VALUES(name),
  color_hex = VALUES(color_hex);
