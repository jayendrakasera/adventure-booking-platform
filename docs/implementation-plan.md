# Implementation roadmap

## Phase 1 — Foundation
- [x] Repository and application skeleton
- [x] Local PostgreSQL and optional Redis
- [x] Responsive customer discovery page
- [ ] Database migrations and domain model
- [ ] API error contract, validation, and OpenAPI conventions

## Phase 2 — Catalogue and availability
- Admin-managed service categories and configuration
- Resource, schedule, capacity, pricing, and exception management
- Availability for timed, date-based, table, event, and stay inventory

## Phase 3 — Booking engine
- Cart and booking item snapshots
- Atomic inventory holds and expiry
- Automatic confirmation and manual approval queues
- Online and staff-created walk-in bookings

## Phase 4 — Payments and ticketing
- Razorpay order creation and server-side verification
- Signed, idempotent webhook processing
- Full and advance payment allocation
- QR ticket issue, scan, cancellation, and refund flows

## Phase 5 — Packages and operations
- Admin-defined packages and customer-created combinations
- Customer account and booking history
- Staff workspace, check-in, and operational dashboard
- Restaurant, event, cottage, and villa workflows

## Phase 6 — Production readiness
- Automated tests, concurrency tests, and security review
- Deployment pipeline, backups, monitoring, and runbook
- User acceptance testing against actual business rules

## Business decisions still needed
- Confirm canonical list of all 18 services.
- Per-service duration, hours, buffers, capacity, resources, pricing, tax, and age/safety rules.
- Accommodation occupancy, check-in/out, blackout dates, and cancellation policy.
- Restaurant table map, seating duration, and reservation policy.
- Event request fields, approval SLA, deposit, and cancellation rules.
- Mixed-basket settlement when automatic and manual items are combined.
- Advance-payment percentage and payment deadline by service/category.
