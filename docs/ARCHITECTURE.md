# Architecture

## Client
Godot 4 renders graphics, UI, animation, and user input. The client never determines authoritative positions, items, combat outcomes, or rewards.

## Backend
Java 21 + Spring Boot modular monolith. REST for account and administrative operations; versioned WebSocket messaging for real-time gameplay in future milestones. Validate all incoming actions server-side.

## Persistence
PostgreSQL 17 with versioned migrations in a future milestone. The 0.0.1 backend deliberately does not connect to a database; Compose runs a development PostgreSQL instance independently.

## Assets
Keep ownership and license metadata for every asset. No proprietary graphics or sounds are committed without permission.

## Scope
0.0.1 includes only a health endpoint, minimal Godot placeholder, documentation and local scaffolding. It is not yet a playable game.
