# Contributing

1. Open an issue describing the desired behavior and acceptance criteria.
2. Create a branch (`feat/*`, `fix/*`, `chore/*`).
3. Keep commits focused; add tests for changed server behavior.
4. Use PRs into `main`. Do not commit secrets or unlicensed graphics/audio.
5. Run `cd server && mvn test` and open the client in Godot before requesting review.

The server is authoritative: clients send intent, not trusted world state. Version protocol changes and document migrations.

## Asset provenance
Each new visual/audio asset must be accompanied by a record of source, owner, license/permission, usage restrictions, and checksum before distribution.
