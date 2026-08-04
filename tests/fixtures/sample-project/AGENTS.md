# Sample Project — Agent Directives

## CRITICAL Conventions

- **CRITICAL**: always use `OnClientEvent` for RemoteEvents (NOT `.Event`)
- **MUST**: disconnect all `:Connect()` handlers in `KnitDestroy`
- **never**: use magic numbers — all constants in `src/Constants.lua` as UPPER_SNAKE_CASE
- **always**: mock `Players:GetPlayerByUserId` → `nil` for no-op replication tests

## Testing

- Run tests with: `lua tests/run_tests.lua`
- CI check name: `test (lua)`

## Commits

Conventional commits: `feat:`, `fix:`, `docs:`, `refactor:`, `chore:`
