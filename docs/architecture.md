# Architecture overview

## Decision
Start with a modular monolith. Booking inventory, booking state, and payment state need clear transactional boundaries; microservices would add complexity before workflows stabilize.

## Applications
- Web: one React application with customer, admin, and staff route groups.
- API: Spring Boot REST API organized by business capability.
- Database: PostgreSQL is the source of truth.
- Cache: Redis is optional and must never be the source of truth for inventory.

## Core capabilities
1. Identity and access: customer, administrator, and staff roles.
2. Catalogue: categories, services, prices, packages, and configurable booking/confirmation modes.
3. Availability: timed capacity, date capacity, resource allocation, table availability, and date-range stay inventory.
4. Booking: one booking can contain multiple items; each item stores service, schedule, quantity, price snapshot, and approval state.
5. Payments: full/advance collection, provider references, webhook idempotency, refunds, and payment allocation.
6. Tickets: unpredictable QR token, server-side validation, scan history, and check-in rules.
7. Operations: manual approval queue, walk-in creation, staff check-in, and audit trail.

## Inventory invariants
- Revalidate and reserve availability inside a database transaction.
- Prevent overselling with row locks or conditional atomic updates and suitable constraints.
- Expire temporary holds and release them with scheduled cleanup.
- Never trust browser payment-success redirects; verify provider signatures and process signed webhooks.
- Persist webhook events with unique provider event IDs for idempotency.
- Manual approval requests should not reserve scarce inventory indefinitely; allocate on approval after a fresh availability check.

## Booking models
- TIME_SLOT: activities with start/end times and capacity.
- DATE_CAPACITY: day tickets or date-specific pool access.
- DATE_RANGE: cottages and villas with check-in/check-out dates.
- TABLE: restaurant table/time reservations.
- EVENT: party lawn and event reservations.

## Mixed booking behavior
Each item retains its confirmation mode and lifecycle. Manual items must not silently confirm. The business must decide whether mixed baskets split settlement or use all-or-nothing payment before checkout is finalized.

## Security baseline
- Adaptive password hashing and server-side role authorization.
- Secrets outside Git, via environment variables or a secrets manager.
- Verify Razorpay payment and webhook signatures on the backend.
- Store only hashes of QR ticket secrets where practical.
- Audit privileged changes to pricing, inventory, approvals, refunds, and staff permissions.
