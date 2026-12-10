# Wonderland Ressurect

A modern 2D MMORPG inspired by classic turn-based online RPGs, rebuilt from scratch.

> **Status:** pre-alpha — `0.0.1-SNAPSHOT`. This is a new implementation, not an official Wonderland Online server or client.

## Goals
- Own 2D client and authoritative multiplayer server.
- Modular systems: exploration, characters, NPCs, combat, inventory, companions and crafting.
- Repeatable local development and a documented, testable codebase.
- Original or appropriately licensed assets only in distributable builds.

## Technology
| Layer | Stack |
|---|---|
| Server | Java 21, Spring Boot 3, Maven |
| Client | Godot 4 / GDScript |
| Persistence | PostgreSQL 17 (planned; current bootstrap uses no database) |
| Transport | REST for account/admin flows, WebSocket for real-time gameplay (planned) |
| Local infrastructure | Docker Compose |

## Quick start

**Server:** install JDK 21 and Maven 3.9+, then:

```bash
cd server
mvn test
mvn spring-boot:run
```

Check `http://localhost:8080/api/v1/health`, expecting `{"status":"UP","service":"wonderland-ressurect"}`.

**Client:** open `client/project.godot` in Godot 4.3+ and run the main scene (F5). The initial scene is a placeholder, not a playable world.

**Database (optional):** `docker compose up -d db`; credentials in Compose are **local-development defaults only**. The server is not connected to the database yet.

## Repository layout
- `server/`: Java API and tests
- `client/`: Godot project
- `assets/`: asset workflow documentation
- `tools/`: future import and conversion tools
- `shared/`: future versioned protocols
- `database/`: planned migrations
- `infra/`: infrastructure notes
- `docs/`: architecture and game design

See [roadmap](ROADMAP.md), [architecture](docs/ARCHITECTURE.md), and [contributing guide](CONTRIBUTING.md).

## Intellectual property
Independent fan-inspired engineering project. Original game names, characters, graphics, audio and other protected materials belong to their respective owners. **Do not commit, redistribute or publish extracted proprietary assets without appropriate permission.** No official affiliation or endorsement is claimed.
