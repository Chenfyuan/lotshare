INSERT INTO cities (id, code, name, country_code) VALUES (1, 'GZ', '广州', 'CN');
INSERT INTO subway_lines (id, code, name, color_hex, city_id) VALUES (1, '2', '2号线', '#1E90FF', 1);
INSERT INTO subway_stations (id, code, name, sequence_index, latitude, longitude, has_restroom, line_id)
VALUES (1, 'GZ2-01', '嘉禾望岗', 1, 23.2463, 113.2671, true, 1);
INSERT INTO subway_stations (id, code, name, sequence_index, latitude, longitude, has_restroom, line_id)
VALUES (2, 'GZ2-02', '三元里', 2, 23.1834, 113.2599, true, 1);
