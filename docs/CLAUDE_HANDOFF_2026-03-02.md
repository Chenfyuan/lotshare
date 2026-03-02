# LotShare Claude Handoff (2026-03-02)

## Scope

This document is a practical handoff export for moving the project context into Claude.

It includes:
- Current architecture
- Implemented product decisions
- Key frontend/backend files
- Recent in-progress changes
- API contracts and database notes
- Known warnings / next steps

It does **not** include hidden Codex runtime prompts, private tool state, or non-project internal memory that is not stored in the repository.

## Project Overview

LotShare is a Flutter app with a Spring Boot backend.

Core product areas:
- Explore map page for nearby public toilets / mother-baby rooms
- List pages, including subway toilet list
- Publish flow for public toilets and subway station toilets
- Review/comments
- User profile
- Featured “必拉榜”
- Metro data management (cities, lines, stations)

## Repository Structure

### Frontend (Flutter)

Main directories:
- `/Users/linwj44/windsurfProject/lotshare/lib/pages`
- `/Users/linwj44/windsurfProject/lotshare/lib/services`
- `/Users/linwj44/windsurfProject/lotshare/lib/models`
- `/Users/linwj44/windsurfProject/lotshare/lib/widgets`

Key files:
- `/Users/linwj44/windsurfProject/lotshare/lib/main.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/pages/explore_page.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/pages/list_page.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/pages/subway_toilet_page.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/pages/publish_page.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/pages/review_page.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/pages/profile_page.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/services/metro_service.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/services/review_service.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/services/user_service.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/services/featured_toilet_service.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/models/metro_models.dart`

### Backend (Spring Boot)

Main package:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro`

Key layers:
- `controller`
- `service`
- `repository`
- `domain`
- `dto`

Important backend files:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/MetroBackendApplication.java`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/resources/application.yml`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/SubwayStationController.java`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/SubwayStationRestroomController.java`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/MetroImportController.java`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/ReviewController.java`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/UserController.java`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/FeaturedToiletController.java`

## Runtime / Environment

### Flutter

- Standard Flutter project
- Uses AMap / GaoDe map plugins on mobile
- iOS simulator had prior AMap binary architecture issues; real device usage was targeted

### Backend

Configured in:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/resources/application.yml`

Current settings:
- Spring Boot app name: `metro-backend`
- Port: `8081`
- DB: MariaDB
- JDBC URL: `jdbc:mariadb://localhost:3306/lotshare?useUnicode=true&characterEncoding=utf8&useSSL=false`
- Username: `root`
- Password: `123456`
- `spring.jpa.hibernate.ddl-auto=update`
- `spring.jpa.open-in-view=false`

This means schema changes should auto-apply on backend restart if compatible with Hibernate DDL update.

## Current Product Decisions

### 1. Publish flow is two-step

User decided the publish flow should **not** use tabs inside the publish page.

Current flow:
1. Tap publish entry
2. Show type picker modal
3. Choose:
   - `公共卫生间`
   - `地铁站卫生间`
4. Open the corresponding page

Relevant files:
- `/Users/linwj44/windsurfProject/lotshare/lib/main.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/pages/publish_page.dart`

Notes:
- The type picker modal supports glass / non-glass mode based on `AppThemeScope.of(context).useGlassEffect`.

### 2. Subway toilet page has a dedicated UI

`subway_toilet_page.dart` is a dedicated page, not just a simple data-source switch from the normal list page.

Current intended UI:
- Fixed top card
- Below it: station step list
- Step list shows:
  - Numbered circular marker
  - Station name
  - Toilet location summary (middle area, multiline)
  - `wc` icon on the right if restroom exists

Relevant file:
- `/Users/linwj44/windsurfProject/lotshare/lib/pages/subway_toilet_page.dart`

### 3. Subway restroom data model moved to independent resource

This was the latest architectural shift:

Old model:
- `subway_stations` stored `has_restroom` and `restroom_location`

New model:
- `subway_station_restrooms` is the source of truth
- `subway_stations.has_restroom` and `subway_stations.restroom_location` remain as **summary fields**

This supports:
- Multiple restrooms per station
- Separate lifecycle for subway restroom entries
- Better future compatibility with editing, deletion, moderation, and structured metadata

## Subway Restroom Data Model (Latest)

### Summary table

Table: `subway_stations`

Still keeps:
- `has_restroom`
- `restroom_location`

But these are now summary / cache fields for quick station list rendering.

### Source-of-truth table

Table:
- `subway_station_restrooms`

Entity:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/domain/SubwayStationRestroom.java`

Fields:
- `id`
- `station_id`
- `zone_tag`
- `location_desc`
- `note`
- `feature_tags` (comma-separated string in DB)
- `is_available`
- `created_at`
- `updated_at`

### Summary refresh logic

Service:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service/SubwayStationRestroomSummaryService.java`

Behavior:
- After create / update / delete of a restroom record:
  - Query available restrooms for the station
  - Set `subway_stations.has_restroom`
  - Set `subway_stations.restroom_location` to the first available restroom’s `location_desc`

This means the subway list page still reads a station-level summary, but that summary is derived from the new detail table.

## Backend APIs

### Existing metro APIs

- `GET /api/v1/cities`
- `GET /api/v1/lines?cityCode=...`
- `GET /api/v1/stations?cityCode=...&lineCode=...`
- `GET /api/v1/stations/{cityCode}/{lineCode}/{stationCode}`
- `POST /api/v1/stations`
- `PUT /api/v1/stations/{cityCode}/{lineCode}/{stationCode}`
- `DELETE /api/v1/stations/{cityCode}/{lineCode}/{stationCode}`

### New subway restroom APIs

Controller:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/SubwayStationRestroomController.java`

Routes:
- `GET /api/v1/stations/{cityCode}/{lineCode}/{stationCode}/restrooms`
- `POST /api/v1/stations/{cityCode}/{lineCode}/{stationCode}/restrooms`
- `PUT /api/v1/stations/{cityCode}/{lineCode}/{stationCode}/restrooms/{restroomId}`
- `DELETE /api/v1/stations/{cityCode}/{lineCode}/{stationCode}/restrooms/{restroomId}`

Request DTO:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/dto/SubwayStationRestroomRequest.java`

Response DTO:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/dto/SubwayStationRestroomResponse.java`

### Import API

Import controller:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/MetroImportController.java`

Import DTO:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/dto/MetroImportRequest.java`

Current import behavior:
- Supports new `restrooms` array under each station
- Still accepts legacy `hasRestroom + restroomLocation`
- Import clears old restroom detail rows for the station, recreates detail rows, then refreshes the station summary

## Frontend Metro Data Access

Service:
- `/Users/linwj44/windsurfProject/lotshare/lib/services/metro_service.dart`

Current methods:
- `fetchCities()`
- `fetchLines(cityCode)`
- `fetchStations(cityCode, lineCode)`
- `createStationRestroom(...)`

The service caches city / line / station lists for 5 minutes.

Important:
- Subway list page (`subway_toilet_page.dart`) currently reads station summaries via `fetchStations(...)`
- It does **not** directly call the restroom detail endpoint for list rendering
- The list page shows the summary `restroomLocation` from `MetroStation`

## Current UI Logic Details

### Subway list page (`subway_toilet_page.dart`)

What it shows:
- Station steps
- `restroomLocation` in the middle area of each row

How it gets data:
- Fetches `/api/v1/stations`
- Parses `MetroStation.restroomLocation`
- Displays it in the step row

This means:
- If restroom records were created through the new API, summary should be in sync
- If someone inserts rows directly into `subway_station_restrooms` in SQL, the list page will **not** update until summary fields are refreshed

### Subway publish page (`publish_page.dart`)

The `地铁站卫生间` publish page is now a real form.

It supports:
- Load metro cities / lines / stations from backend
- Choose:
  - city
  - line
  - station
- Enter:
  - zone
  - restroom location description
  - tags
  - notes
- Pick local images (currently local-only preview)
- Submit to new subway restroom API via `createStationRestroom(...)`

On successful submit:
- Backend writes the detail row
- Backend refreshes station summary
- Flutter updates the selected station summary in current local state

Limitation:
- Images are **not** uploaded yet. They are local-only UI state right now.

## Other Implemented Backend Areas

There are already backend modules for:
- Reviews / comments
- User profile
- Featured toilets (`必拉榜`)

Related files:
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service/ReviewService.java`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service/AppUserService.java`
- `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service/FeaturedToiletService.java`

The Flutter side is already wired for these areas:
- `/Users/linwj44/windsurfProject/lotshare/lib/services/review_service.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/services/user_service.dart`
- `/Users/linwj44/windsurfProject/lotshare/lib/services/featured_toilet_service.dart`

## Migration for Existing Data

Because the new source of truth is `subway_station_restrooms`, legacy station summary data may need backfill.

Prepared migration script:
- `/Users/linwj44/windsurfProject/lotshare/backend/sql/migrate_subway_station_summaries_to_restrooms.sql`

Purpose:
- Convert existing non-empty `subway_stations.restroom_location` into detail rows in `subway_station_restrooms`
- Avoid duplicate insertion when a matching detail row already exists

Recommended steps:
1. Restart backend so Hibernate creates the new table
2. Run the migration SQL once
3. Verify list page and publish flow

## Validation Status

### Backend

Last verified:
- `cd /Users/linwj44/windsurfProject/lotshare/backend && mvn -q -DskipTests compile`

Status:
- Compile passed after adding subway restroom resource

### Flutter

Last verified:
- `flutter analyze /Users/linwj44/windsurfProject/lotshare/lib/models/metro_models.dart /Users/linwj44/windsurfProject/lotshare/lib/services/metro_service.dart /Users/linwj44/windsurfProject/lotshare/lib/pages/publish_page.dart /Users/linwj44/windsurfProject/lotshare/lib/pages/subway_toilet_page.dart`

Status:
- No compile errors
- Existing `info`-level lints remain, mostly:
  - `use_build_context_synchronously`
  - deprecated `withOpacity`
  - deprecated `surfaceVariant`
  - `prefer_const_constructors`

These were not treated as blockers.

## Known Technical Constraints / Caveats

### 1. Map platform views

AMap platform views were previously sensitive inside complex modal/tab/page structures.

Past decision:
- Avoid `TabBarView` for the publish modal flow
- Use type picker first, then enter a dedicated page

This reduced platform-view instability (dark overlay without visible content).

### 2. Subway list page reads summaries, not detail rows

This is intentional for now.

Tradeoff:
- Fast and simple list rendering
- But direct DB changes to detail rows do not immediately reflect unless summary refresh happens

If moving this to a fully normalized read model later, the next step is likely:
- Add a station-detail aggregation API
- Or join detail rows into the station list response

### 3. Images not persisted for subway restroom publish

The subway publish page currently picks images locally, but the backend subway restroom API has no file upload endpoint yet.

If Claude continues this area, likely next implementation:
- Add upload endpoint or object storage integration
- Extend restroom entity with image metadata table

## Immediate Next Steps (Recommended)

Priority order:

1. Verify DB migration in MariaDB
- Confirm `subway_station_restrooms` exists
- Run `/Users/linwj44/windsurfProject/lotshare/backend/sql/migrate_subway_station_summaries_to_restrooms.sql`

2. End-to-end test subway publish
- Open app
- Publish `地铁站卫生间`
- Submit a restroom
- Confirm:
  - Detail row is created
  - `subway_stations.restroom_location` is refreshed
  - Subway list page shows updated location

3. Add edit/delete UI for subway restroom records
- Backend already supports `PUT` / `DELETE`
- Frontend still lacks management UI

4. Add image upload for subway restroom publish

## Useful Commands

### Backend

```bash
cd /Users/linwj44/windsurfProject/lotshare/backend
mvn spring-boot:run
```

Compile only:

```bash
cd /Users/linwj44/windsurfProject/lotshare/backend
mvn -q -DskipTests compile
```

### Flutter

```bash
cd /Users/linwj44/windsurfProject/lotshare
flutter pub get
flutter run
```

Analyze selected files:

```bash
flutter analyze \
  /Users/linwj44/windsurfProject/lotshare/lib/pages/publish_page.dart \
  /Users/linwj44/windsurfProject/lotshare/lib/pages/subway_toilet_page.dart \
  /Users/linwj44/windsurfProject/lotshare/lib/services/metro_service.dart \
  /Users/linwj44/windsurfProject/lotshare/lib/models/metro_models.dart
```

## High-Value Files for Claude to Read First

If Claude needs to continue development efficiently, start with:

1. `/Users/linwj44/windsurfProject/lotshare/lib/pages/publish_page.dart`
2. `/Users/linwj44/windsurfProject/lotshare/lib/pages/subway_toilet_page.dart`
3. `/Users/linwj44/windsurfProject/lotshare/lib/services/metro_service.dart`
4. `/Users/linwj44/windsurfProject/lotshare/lib/models/metro_models.dart`
5. `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service/SubwayStationRestroomService.java`
6. `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service/SubwayStationRestroomSummaryService.java`
7. `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service/SubwayStationService.java`
8. `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/service/MetroImportService.java`
9. `/Users/linwj44/windsurfProject/lotshare/backend/src/main/java/com/lotshare/metro/controller/SubwayStationRestroomController.java`

## Suggested Prompt Seed for Claude

Suggested context prompt:

> This Flutter + Spring Boot project is called LotShare. The latest architectural change is that subway station restrooms are now modeled as a separate resource (`subway_station_restrooms`) and station-level `restroom_location` is only a summary field refreshed from restroom details. The Flutter subway publish page already submits to the new restroom API, while the subway list page still reads the station summary via `/api/v1/stations`. Start by reading the handoff file and then inspect `publish_page.dart`, `subway_toilet_page.dart`, `metro_service.dart`, `SubwayStationRestroomService.java`, and `SubwayStationRestroomSummaryService.java`.

