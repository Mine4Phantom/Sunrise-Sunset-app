# Sunrise Sunset App

Full-stack take-home built with **Sinatra (Ruby)** + **ActiveRecord (SQLite)** on the backend and **React + Vite + TypeScript + Recharts** on the frontend.

## Features
- Search by **location name** (e.g., Lisbon, Berlin), **start date**, **end date**
- Caches results in SQLite; only calls external APIs for **missing** days
- Handles invalid locations, missing params, API failures, and **polar day/night** (no sunrise/sunset)
- Computes **Golden Hour** (1h after sunrise, 1h before sunset), returns local time using the location’s timezone
- Table + chart UI; voice-over demo instructions included

## Quick start

### 1) Backend (Ruby / Sinatra)
```bash
cd server
cp .env.example .env
bundle install
bundle exec rake db:create db:migrate
bundle exec rackup     # http://localhost:4567
```

### 2) Frontend (React / Vite)
```bash
cd ../client
npm install
npm run dev            # http://localhost:5173
```

The frontend expects the backend at `http://localhost:4567` (configurable via `VITE_API_BASE_URL`).

## API
`GET /api/sun?location=Lisbon&start=2025-08-10&end=2025-08-12`

Returns JSON:
```json
{
  "location": {"name":"Lisbon","lat":38.7223,"lng":-9.1393,"tzid":"Europe/Lisbon"},
  "range": {"start":"2025-08-10","end":"2025-08-12"},
  "days": [
    {
      "date":"2025-08-10",
      "sunrise":"2025-08-10T06:45:10+01:00",
      "sunset":"2025-08-10T20:34:08+01:00",
      "day_length": 49780,
      "golden_hour_morning_start":"2025-08-10T06:45:10+01:00",
      "golden_hour_morning_end":"2025-08-10T07:45:10+01:00",
      "golden_hour_evening_start":"2025-08-10T19:34:08+01:00",
      "golden_hour_evening_end":"2025-08-10T20:34:08+01:00"
    }
  ]
}
```

> **Note**: Times are **local** for the location by using Sunrise-Sunset API’s `tzid` param. If polar day/night makes sunrise/sunset undefined, those fields are `null`.

## External services & attribution
- **Geocoding:** OpenStreetMap **Nominatim** (free tier; respect usage policy; set `NOMINATIM_EMAIL` for identification)
- **Sun events:** **sunrise-sunset.org** (free; add visible attribution link in UI footer)

## Decisions
- Sinatra for speed and small surface area.
- `timezone_finder` gem maps lat/lng → IANA TZ (`Europe/Lisbon`) **offline**, so we don’t need Google/Geonames.
- Golden Hour approximated as 1 hour after sunrise & 1 hour before sunset (simple, consistent).
- 31-day guardrail per request to avoid rate-limit issues.
