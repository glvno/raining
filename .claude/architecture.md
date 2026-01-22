# Architecture

## Backend Contexts

### Raining.Accounts
User management and authentication.

- User registration and login
- Bearer token authentication (base64-url-encoded, stored in DB)
- Magic link login support
- Sudo mode for sensitive operations (20-minute window)

**Key files:**
- `lib/raining/accounts.ex` - Context module
- `lib/raining_web/user_auth.ex` - Bearer token plug

### Raining.Accounts.Scope
Caller scope abstraction for authorization, logging, and PubSub scoping. Carries current user info and can be extended with privilege fields.

### Raining.Droplets
Social posts with geolocation.

- Create droplets with content + coordinates
- Local feed: shows droplets from same contiguous rain area
- Global feed: all droplets regardless of location
- Uses `RainStatusCache` for efficient rain lookups

**Key files:**
- `lib/raining/droplets.ex` - Context module
- `lib/raining/droplets/droplet.ex` - Schema with PostGIS point

### Raining.Weather
Open-Meteo API integration for rain detection.

- `is_raining?/2` - Point-in-time rain check
- `find_rain_area/2` - BFS to discover contiguous rain areas
- Configurable grid step for coordinate rounding

**Key files:**
- `lib/raining/weather.ex` - Context module

## Router Pipelines

| Pipeline | Purpose |
|----------|---------|
| `:browser` | HTML responses with CSRF, sessions |
| `:api` | JSON API with OpenAPI spec injection |
| `:auth` | Authenticated JSON API (requires Bearer token) |

## API Endpoints

**Public** (`/api`):
- `POST /users/register` - Create account
- `POST /users/login` - Get session token
- `DELETE /users/logout` - Invalidate token

**Authenticated** (`/api` with Bearer token):
- `GET /me` - Current user info
- `POST /droplets` - Create droplet
- `GET /droplets/feed` - Local rain-area feed
- `GET /droplets/global-feed` - All droplets
- `GET /droplets/:id` - Single droplet
- `GET /weather/check` - Rain status at location

## Frontend Structure

React Router 7 with file-based routing in `frontend/app/routes/`.

**Key dependencies:**
- Leaflet + MarkerCluster for maps
- Tailwind CSS v4 with Vite plugin
- Vitest for testing

## Database

PostgreSQL with PostGIS extension for geospatial queries.

- `users` - Account data
- `users_tokens` - Session/magic link tokens
- `droplets` - Posts with `location` (PostGIS point)

## Dev Tools

| Tool | URL | Purpose |
|------|-----|---------|
| Swagger UI | `/swagger` | API documentation |
| LiveDashboard | `/dev/dashboard` | Metrics and debugging |
| Mailbox | `/dev/mailbox` | Email preview |
| Tidewave | MCP integration | Elixir dev assistance |
