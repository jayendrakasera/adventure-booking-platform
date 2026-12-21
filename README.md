# Adventure Booking Platform

A booking, ticketing, and operations platform for a single-location destination with activities, food, events, and accommodation.

## Current status

Foundation scaffold committed. The customer discovery page, Spring Boot API module, PostgreSQL migration baseline, public catalogue read endpoints, local Docker services, and architecture notes are in place. Booking, payment, authentication, staff/admin workflows, and production integrations are not implemented yet.

## Technology

- Java 21, Spring Boot 3.4, Maven
- PostgreSQL 17, Flyway
- React 19, TypeScript, Vite
- Docker Compose; optional Redis profile
- Planned payment provider: Razorpay

## Repository layout

- apps/api — Spring Boot REST API
- apps/web — React customer/admin/staff application
- infra — local development services
- docs — architecture and implementation roadmap

## Run locally

1. Start the database:
   ```bash
   docker compose -f infra/docker-compose.yml up -d postgres
   ```
2. Start the API from the repository root:
   ```bash
   ./mvnw -pl apps/api spring-boot:run
   ```
   If Maven Wrapper has not yet been generated, use `mvn -pl apps/api spring-boot:run`.
3. Start the frontend:
   ```bash
   cd apps/web
   npm install
   npm run dev
   ```
4. API health: `http://localhost:8080/api/v1/health`
5. OpenAPI UI: `http://localhost:8080/swagger-ui.html`

The local database defaults are for development only. Override DB_URL, DB_USERNAME, DB_PASSWORD and Docker POSTGRES_* variables for your environment. Never commit credentials.

## Important business configuration

The catalogue is intentionally not seeded with guessed prices or service rules. The discovery notes mention 18 services; the canonical service list, pricing, hours, capacities, booking durations, cancellation rules, and confirmation mode for each must be confirmed with the business before go-live.

See [Architecture](docs/architecture.md) and [Implementation Plan](docs/implementation-plan.md).
