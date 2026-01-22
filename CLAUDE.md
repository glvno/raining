# Raining

A location-based social app where users share "droplets" (posts) that appear only to others in the same contiguous rain area.

## Stack

- **Backend:** Phoenix 1.8 (Elixir) with PostgreSQL + PostGIS
- **Frontend:** React Router 7, TypeScript, Tailwind CSS v4, Leaflet maps
- **API:** OpenAPI spec with Swagger UI at `/swagger`

## Commands

```bash
# Backend
mix setup              # Full setup (deps, DB, assets)
mix phx.server         # Dev server at localhost:4000
mix test               # Run tests
mix precommit          # Pre-commit checks (compile, format, test)

# Frontend (cd frontend)
npm run dev            # Dev server
npm run build          # TypeScript + Vite build
npm run test           # Vitest tests
```

## Guidelines

- [Architecture](.claude/architecture.md) - Contexts, auth, API design
- [Commands](.claude/commands.md) - Full command reference
- [Testing](.claude/testing.md) - Test patterns and fixtures
