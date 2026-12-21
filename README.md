# Adventure Booking Platform

A full-stack booking, ticketing, and operations platform for a multi-activity destination.

## Planned capabilities

- Customer discovery, availability, multi-service cart, and booking checkout
- Slot, date-capacity, table, event, and date-range inventory models
- Automatic and staff-approved booking workflows
- Full and advance payments through Razorpay (credentials configured outside source control)
- QR tickets and staff check-in
- Admin and staff workspaces
- Fixed packages and customer-created combinations
- Online and walk-in bookings

## Architecture

The project starts as a modular monolith. Backend: Java 21, Spring Boot, PostgreSQL. Frontend: React, TypeScript, Vite. Docker Compose supports local development.

## Repository layout

```text
apps/api/       Spring Boot API
apps/web/       React customer/admin/staff application
docs/           Architecture and implementation notes
infra/          Local development infrastructure
```

## Getting started

Setup instructions will be added as the application skeleton is implemented. Never commit real credentials; use environment variables and local-only `.env` files.

## Status

Foundation stage. Business operating rules, service catalogue/pricing, payment credentials, and production infrastructure remain configurable rather than hard-coded.
