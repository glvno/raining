# Commands

## Backend (Elixir/Phoenix)

### Setup & Development

```bash
mix setup                    # Install deps, create DB, run migrations, build assets
mix phx.server               # Start Phoenix at localhost:4000
iex -S mix phx.server        # Start with IEx console
```

### Database

```bash
mix ecto.create              # Create database
mix ecto.migrate             # Run migrations
mix ecto.reset               # Drop, create, migrate, seed
mix ecto.setup               # Create, migrate, seed
```

### Testing & Quality

```bash
mix test                     # Run all tests
mix test path/to/test.exs    # Run specific file
mix test path/to/test.exs:42 # Run test at line
mix format                   # Format Elixir code
mix compile --warnings-as-errors
mix precommit                # Full check: compile, format, deps unlock, test
```

### Assets

```bash
mix assets.setup             # Install Tailwind and esbuild
mix assets.build             # Build assets
mix assets.deploy            # Build and minify for production
```

## Frontend (React)

All commands from `frontend/` directory:

```bash
npm run dev                  # Start React Router dev server
npm run build                # TypeScript compile + Vite build
npm run lint                 # ESLint
npm run preview              # Preview production build
npm run test                 # Vitest watch mode
npm run test:run             # Vitest single run
```

## Mix Aliases

Defined in `mix.exs`:

| Alias | Expands To |
|-------|-----------|
| `setup` | deps.get, ecto.setup, assets.setup, assets.build |
| `ecto.setup` | ecto.create, ecto.migrate, seeds |
| `ecto.reset` | ecto.drop, ecto.setup |
| `precommit` | compile --warnings-as-errors, deps.unlock --unused, format, test |
