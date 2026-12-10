# Local development

Prerequisites: JDK 21, Maven 3.9+, Godot 4.3+, Docker Compose (optional).

## Server
Run `cd server && mvn test` then `mvn spring-boot:run`. Check `http://localhost:8095/api/v1/health`.

## Client
Open `client/project.godot` in Godot and run the project with F5. The first scene shows placeholder text.

## PostgreSQL (optional)
Run `docker compose up -d db` at repository root. The initial server does not yet use PostgreSQL. Never deploy the Compose example credentials publicly.
