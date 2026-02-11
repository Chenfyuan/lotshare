-- Seed reviews for featured toilets (必拉榜评论)
-- This script assumes featured_toilets has been populated.

-- 广州塔观景公厕
INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10001, CAST(ft.id AS CHAR), 'u100', '张三', NULL, 4.8,
       '风景很好，卫生也到位，体验不错。', 12, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '广州塔观景公厕' LIMIT 1;

INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10002, CAST(ft.id AS CHAR), 'u101', '李四', NULL, 4.6,
       '人流多但管理不错，标识清晰。', 8, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '广州塔观景公厕' LIMIT 1;

-- 越秀公园游客中心公厕
INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10003, CAST(ft.id AS CHAR), 'u102', '王五', NULL, 4.7,
       '设施齐全，有母婴室，值得推荐。', 9, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '越秀公园游客中心公厕' LIMIT 1;

-- 上海外滩公厕
INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10004, CAST(ft.id AS CHAR), 'u103', '赵六', NULL, 4.9,
       '24小时很方便，环境干净。', 15, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '上海外滩公厕' LIMIT 1;

INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10005, CAST(ft.id AS CHAR), 'u104', '小七', NULL, 4.5,
       '位置好找，排队不长。', 6, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '上海外滩公厕' LIMIT 1;

-- 北京天安门广场公厕
INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10006, CAST(ft.id AS CHAR), 'u105', '阿晨', NULL, 4.4,
       '人多但维护尚可，指引明显。', 5, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '北京天安门广场公厕' LIMIT 1;

-- 深圳湾公园公厕
INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10007, CAST(ft.id AS CHAR), 'u106', '海风', NULL, 4.7,
       '靠海风景好，干净整洁。', 11, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '深圳湾公园公厕' LIMIT 1;

-- 成都宽窄巷子公厕
INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10008, CAST(ft.id AS CHAR), 'u107', '小北', NULL, 4.2,
       '景区内人多，偶尔排队。', 4, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '成都宽窄巷子公厕' LIMIT 1;

-- 杭州西湖公厕
INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10009, CAST(ft.id AS CHAR), 'u108', '西湖游', NULL, 4.6,
       '沿线分布合理，卫生不错。', 7, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '杭州西湖公厕' LIMIT 1;

-- 重庆洪崖洞公厕
INSERT INTO reviews (id, location_id, user_id, user_name, user_avatar_url, rating, comment, like_count, report_count, created_at, updated_at)
SELECT 10010, CAST(ft.id AS CHAR), 'u109', '山城客', NULL, 4.3,
       '夜间也比较干净，灯光明亮。', 6, 0, NOW(), NOW()
FROM featured_toilets ft WHERE ft.name = '重庆洪崖洞公厕' LIMIT 1;

-- Optional photo examples
INSERT INTO review_photos (review_id, position, url) VALUES
  (10001, 0, 'https://via.placeholder.com/300'),
  (10004, 0, 'https://via.placeholder.com/300'),
  (10004, 1, 'https://via.placeholder.com/300'),
  (10007, 0, 'https://via.placeholder.com/300');
