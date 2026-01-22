# Testing

## Backend (ExUnit)

### Structure

```
test/
├── raining/           # Context tests
│   ├── accounts_test.exs
│   ├── droplets_test.exs
│   └── weather_test.exs
├── raining_web/       # Controller tests
│   └── controllers/
└── support/           # Fixtures and helpers
    ├── fixtures/
    │   ├── accounts_fixtures.ex
    │   └── droplets_fixtures.ex
    ├── conn_case.ex
    └── data_case.ex
```

### Running Tests

```bash
mix test                     # All tests
mix test test/raining/       # Directory
mix test test/file.exs       # Single file
mix test test/file.exs:42    # Specific line
```

### Fixtures

Use fixture modules from `test/support/fixtures/`:

```elixir
import Raining.AccountsFixtures
import Raining.DropletsFixtures

# Create test user
user = user_fixture()

# Create user with specific attributes
user = user_fixture(%{email: "test@example.com"})

# Create droplet for user
droplet = droplet_fixture(%{user_id: user.id})
```

### Database Sandbox

Tests use Ecto SQL Sandbox for isolation. Set up in `test/support/data_case.ex` and `test/support/conn_case.ex`.

For async tests:
```elixir
use Raining.DataCase, async: true
```

### Controller Tests

Use `ConnCase` for API endpoint tests:

```elixir
defmodule RainingWeb.DropletControllerTest do
  use RainingWeb.ConnCase

  import Raining.AccountsFixtures
  import Raining.DropletsFixtures

  setup %{conn: conn} do
    user = user_fixture()
    token = Raining.Accounts.create_session_token(user)

    conn =
      conn
      |> put_req_header("accept", "application/json")
      |> put_req_header("authorization", "Bearer #{token}")

    %{conn: conn, user: user}
  end
end
```

## Frontend (Vitest)

### Running Tests

```bash
cd frontend
npm run test         # Watch mode
npm run test:run     # Single run
```

### Test Utilities

- `@testing-library/react` for component testing
- `@testing-library/user-event` for user interactions
- `jsdom` environment configured in Vitest
