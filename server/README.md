# Server

## Setup
```bash
bundle install
cp .env.example .env
bundle exec rake db:create db:migrate
bundle exec rackup # http://localhost:4567
```

## Tests
```bash
bundle exec rspec
```

## Notes
- Uses SQLite (db/development.sqlite3).
- Caches daily results in `sun_events` with a `locations` table for geocode + tzid.
- Golden Hour = [sunrise, sunrise+1h] and [sunset-1h, sunset].
- Polar days/nights: if sunrise or sunset missing, golden hour for that side is `null`.
