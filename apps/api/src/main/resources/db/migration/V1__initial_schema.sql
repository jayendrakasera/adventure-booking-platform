CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE roles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(40) NOT NULL UNIQUE,
  name VARCHAR(80) NOT NULL
);

CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR(255) NOT NULL UNIQUE,
  phone VARCHAR(30) UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(160) NOT NULL,
  status VARCHAR(24) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','INVITED','SUSPENDED')),
  email_verified_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE user_roles (
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  role_id UUID NOT NULL REFERENCES roles(id),
  PRIMARY KEY (user_id, role_id)
);

CREATE TABLE service_categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(120) NOT NULL,
  slug VARCHAR(140) NOT NULL UNIQUE,
  description TEXT,
  display_order INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE services (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id UUID REFERENCES service_categories(id),
  name VARCHAR(160) NOT NULL,
  slug VARCHAR(180) NOT NULL UNIQUE,
  description TEXT,
  booking_type VARCHAR(30) NOT NULL CHECK (booking_type IN ('TIME_SLOT','DATE_CAPACITY','DATE_RANGE','TABLE','EVENT')),
  pricing_model VARCHAR(24) NOT NULL CHECK (pricing_model IN ('PER_PERSON','PER_UNIT','PER_HOUR','PER_SESSION','FIXED')),
  confirmation_mode VARCHAR(20) NOT NULL DEFAULT 'AUTOMATIC' CHECK (confirmation_mode IN ('AUTOMATIC','MANUAL')),
  default_duration_minutes INTEGER CHECK (default_duration_minutes IS NULL OR default_duration_minutes > 0),
  slot_interval_minutes INTEGER CHECK (slot_interval_minutes IS NULL OR slot_interval_minutes > 0),
  base_price NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (base_price >= 0),
  advance_percent NUMERIC(5,2) NOT NULL DEFAULT 100 CHECK (advance_percent > 0 AND advance_percent <= 100),
  tax_percent NUMERIC(5,2) NOT NULL DEFAULT 0 CHECK (tax_percent >= 0 AND tax_percent <= 100),
  max_party_size INTEGER CHECK (max_party_size IS NULL OR max_party_size > 0),
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_services_category_active ON services(category_id, is_active);

CREATE TABLE service_images (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID NOT NULL REFERENCES services(id) ON DELETE CASCADE,
  image_url TEXT NOT NULL,
  alt_text VARCHAR(200),
  display_order INTEGER NOT NULL DEFAULT 0
);

CREATE TABLE resources (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID NOT NULL REFERENCES services(id),
  name VARCHAR(140) NOT NULL,
  resource_type VARCHAR(40) NOT NULL DEFAULT 'CAPACITY_UNIT',
  capacity INTEGER NOT NULL DEFAULT 1 CHECK (capacity > 0),
  is_active BOOLEAN NOT NULL DEFAULT true,
  UNIQUE(service_id, name)
);

CREATE TABLE operating_hours (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID NOT NULL REFERENCES services(id) ON DELETE CASCADE,
  day_of_week SMALLINT NOT NULL CHECK (day_of_week BETWEEN 1 AND 7),
  opens_at TIME NOT NULL,
  closes_at TIME NOT NULL,
  is_closed BOOLEAN NOT NULL DEFAULT false,
  CHECK (closes_at > opens_at),
  UNIQUE(service_id, day_of_week)
);

CREATE TABLE schedule_exceptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID NOT NULL REFERENCES services(id) ON DELETE CASCADE,
  exception_date DATE NOT NULL,
  is_closed BOOLEAN NOT NULL DEFAULT false,
  opens_at TIME,
  closes_at TIME,
  note VARCHAR(250),
  UNIQUE(service_id, exception_date),
  CHECK (is_closed OR (opens_at IS NOT NULL AND closes_at > opens_at))
);

CREATE TABLE slot_inventory (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID NOT NULL REFERENCES services(id),
  resource_id UUID REFERENCES resources(id),
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  capacity INTEGER NOT NULL CHECK (capacity > 0),
  reserved_count INTEGER NOT NULL DEFAULT 0 CHECK (reserved_count >= 0),
  held_count INTEGER NOT NULL DEFAULT 0 CHECK (held_count >= 0),
  status VARCHAR(20) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN','CLOSED')),
  CHECK (ends_at > starts_at),
  CHECK (reserved_count + held_count <= capacity)
);
CREATE INDEX idx_slot_inventory_lookup ON slot_inventory(service_id, starts_at, status);

CREATE TABLE booking_holds (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  hold_token_hash VARCHAR(128) NOT NULL UNIQUE,
  customer_id UUID REFERENCES users(id),
  expires_at TIMESTAMPTZ NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','CONVERTED','EXPIRED','RELEASED')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_booking_holds_expiry ON booking_holds(expires_at) WHERE status = 'ACTIVE';

CREATE TABLE bookings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_number VARCHAR(32) NOT NULL UNIQUE,
  customer_id UUID REFERENCES users(id),
  source VARCHAR(16) NOT NULL CHECK (source IN ('ONLINE','WALK_IN','ADMIN')),
  status VARCHAR(24) NOT NULL CHECK (status IN ('DRAFT','PENDING_APPROVAL','APPROVED','PENDING_PAYMENT','CONFIRMED','COMPLETED','EXPIRED','REJECTED','CANCELLED')),
  payment_status VARCHAR(24) NOT NULL DEFAULT 'UNPAID' CHECK (payment_status IN ('UNPAID','PENDING','PARTIALLY_PAID','PAID','FAILED','REFUND_PENDING','PARTIALLY_REFUNDED','REFUNDED')),
  customer_name VARCHAR(160) NOT NULL,
  customer_email VARCHAR(255),
  customer_phone VARCHAR(30),
  currency CHAR(3) NOT NULL DEFAULT 'INR',
  subtotal NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (subtotal >= 0),
  tax_total NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (tax_total >= 0),
  discount_total NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (discount_total >= 0),
  grand_total NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (grand_total >= 0),
  amount_paid NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (amount_paid >= 0),
  notes TEXT,
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_bookings_customer_created ON bookings(customer_id, created_at DESC);
CREATE INDEX idx_bookings_status_created ON bookings(status, created_at DESC);

CREATE TABLE booking_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id UUID NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  service_id UUID NOT NULL REFERENCES services(id),
  item_name_snapshot VARCHAR(160) NOT NULL,
  booking_type VARCHAR(30) NOT NULL,
  confirmation_mode VARCHAR(20) NOT NULL,
  status VARCHAR(24) NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','PENDING_APPROVAL','APPROVED','CONFIRMED','REJECTED','CANCELLED','COMPLETED')),
  starts_at TIMESTAMPTZ,
  ends_at TIMESTAMPTZ,
  check_in_date DATE,
  check_out_date DATE,
  quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
  unit_price NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
  tax_amount NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (tax_amount >= 0),
  line_total NUMERIC(12,2) NOT NULL CHECK (line_total >= 0),
  advance_due NUMERIC(12,2) NOT NULL DEFAULT 0 CHECK (advance_due >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CHECK (ends_at IS NULL OR starts_at IS NULL OR ends_at > starts_at),
  CHECK (check_out_date IS NULL OR check_in_date IS NULL OR check_out_date > check_in_date)
);
CREATE INDEX idx_booking_items_booking ON booking_items(booking_id);

CREATE TABLE inventory_allocations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_item_id UUID NOT NULL REFERENCES booking_items(id) ON DELETE CASCADE,
  slot_inventory_id UUID REFERENCES slot_inventory(id),
  resource_id UUID REFERENCES resources(id),
  allocated_quantity INTEGER NOT NULL CHECK (allocated_quantity > 0),
  status VARCHAR(20) NOT NULL CHECK (status IN ('HELD','CONFIRMED','RELEASED')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_allocations_slot_status ON inventory_allocations(slot_inventory_id, status);

CREATE TABLE booking_status_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id UUID NOT NULL REFERENCES bookings(id) ON DELETE CASCADE,
  from_status VARCHAR(24),
  to_status VARCHAR(24) NOT NULL,
  changed_by UUID REFERENCES users(id),
  reason TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id UUID NOT NULL REFERENCES bookings(id),
  provider VARCHAR(30) NOT NULL DEFAULT 'RAZORPAY',
  provider_order_id VARCHAR(120) UNIQUE,
  provider_payment_id VARCHAR(120) UNIQUE,
  amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  currency CHAR(3) NOT NULL DEFAULT 'INR',
  purpose VARCHAR(20) NOT NULL CHECK (purpose IN ('ADVANCE','BALANCE','FULL','REFUND')),
  status VARCHAR(20) NOT NULL CHECK (status IN ('CREATED','PENDING','AUTHORIZED','CAPTURED','FAILED','REFUNDED')),
  idempotency_key VARCHAR(120) UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_payments_booking ON payments(booking_id, created_at DESC);

CREATE TABLE payment_webhook_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  provider VARCHAR(30) NOT NULL,
  provider_event_id VARCHAR(160) NOT NULL,
  event_type VARCHAR(100) NOT NULL,
  payload JSONB NOT NULL,
  signature_valid BOOLEAN NOT NULL,
  processed_at TIMESTAMPTZ,
  processing_error TEXT,
  received_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE(provider, provider_event_id)
);

CREATE TABLE refunds (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  payment_id UUID NOT NULL REFERENCES payments(id),
  provider_refund_id VARCHAR(120) UNIQUE,
  amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  reason TEXT,
  status VARCHAR(20) NOT NULL CHECK (status IN ('PENDING','PROCESSED','FAILED')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE tickets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_item_id UUID NOT NULL REFERENCES booking_items(id),
  ticket_code VARCHAR(40) NOT NULL UNIQUE,
  qr_token_hash VARCHAR(128) NOT NULL UNIQUE,
  status VARCHAR(20) NOT NULL DEFAULT 'VALID' CHECK (status IN ('VALID','USED','CANCELLED','EXPIRED')),
  issued_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  expires_at TIMESTAMPTZ
);
CREATE INDEX idx_tickets_booking_item ON tickets(booking_item_id);

CREATE TABLE ticket_scans (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id UUID NOT NULL REFERENCES tickets(id),
  scanned_by UUID REFERENCES users(id),
  result VARCHAR(20) NOT NULL CHECK (result IN ('ACCEPTED','ALREADY_USED','INVALID','EXPIRED','CANCELLED')),
  scanned_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE accommodation_units (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID NOT NULL REFERENCES services(id),
  name VARCHAR(120) NOT NULL,
  max_occupancy INTEGER NOT NULL CHECK (max_occupancy > 0),
  is_active BOOLEAN NOT NULL DEFAULT true,
  UNIQUE(service_id, name)
);

CREATE TABLE stay_reservations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_item_id UUID NOT NULL UNIQUE REFERENCES booking_items(id),
  accommodation_unit_id UUID NOT NULL REFERENCES accommodation_units(id),
  check_in DATE NOT NULL,
  check_out DATE NOT NULL,
  status VARCHAR(20) NOT NULL CHECK (status IN ('HELD','CONFIRMED','CANCELLED')),
  CHECK (check_out > check_in)
);
CREATE INDEX idx_stay_dates ON stay_reservations(accommodation_unit_id, check_in, check_out);

CREATE TABLE restaurant_tables (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  service_id UUID NOT NULL REFERENCES services(id),
  table_name VARCHAR(80) NOT NULL,
  capacity INTEGER NOT NULL CHECK (capacity > 0),
  is_active BOOLEAN NOT NULL DEFAULT true,
  UNIQUE(service_id, table_name)
);

CREATE TABLE table_reservations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_item_id UUID NOT NULL UNIQUE REFERENCES booking_items(id),
  restaurant_table_id UUID NOT NULL REFERENCES restaurant_tables(id),
  starts_at TIMESTAMPTZ NOT NULL,
  ends_at TIMESTAMPTZ NOT NULL,
  status VARCHAR(20) NOT NULL CHECK (status IN ('HELD','CONFIRMED','CANCELLED')),
  CHECK (ends_at > starts_at)
);
CREATE INDEX idx_table_reservation_time ON table_reservations(restaurant_table_id, starts_at, ends_at);

CREATE TABLE event_reservations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_item_id UUID NOT NULL UNIQUE REFERENCES booking_items(id),
  event_name VARCHAR(160) NOT NULL,
  event_date DATE NOT NULL,
  guest_count INTEGER NOT NULL CHECK (guest_count > 0),
  details JSONB NOT NULL DEFAULT '{}'::jsonb,
  status VARCHAR(20) NOT NULL CHECK (status IN ('REQUESTED','APPROVED','REJECTED','CANCELLED'))
);

CREATE TABLE combo_packages (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(160) NOT NULL,
  description TEXT,
  package_price NUMERIC(12,2) NOT NULL CHECK (package_price >= 0),
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE combo_package_items (
  package_id UUID NOT NULL REFERENCES combo_packages(id) ON DELETE CASCADE,
  service_id UUID NOT NULL REFERENCES services(id),
  quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
  PRIMARY KEY(package_id, service_id)
);

CREATE TABLE coupons (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  code VARCHAR(40) NOT NULL UNIQUE,
  discount_type VARCHAR(12) NOT NULL CHECK (discount_type IN ('PERCENT','FIXED')),
  discount_value NUMERIC(12,2) NOT NULL CHECK (discount_value > 0),
  starts_at TIMESTAMPTZ,
  ends_at TIMESTAMPTZ,
  max_redemptions INTEGER,
  redemption_count INTEGER NOT NULL DEFAULT 0,
  is_active BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE notifications (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id),
  booking_id UUID REFERENCES bookings(id),
  channel VARCHAR(20) NOT NULL CHECK (channel IN ('EMAIL','SMS','WHATSAPP','IN_APP')),
  template_key VARCHAR(100) NOT NULL,
  payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  status VARCHAR(20) NOT NULL DEFAULT 'QUEUED' CHECK (status IN ('QUEUED','SENT','FAILED')),
  sent_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_user_id UUID REFERENCES users(id),
  action VARCHAR(100) NOT NULL,
  entity_type VARCHAR(80) NOT NULL,
  entity_id UUID,
  before_data JSONB,
  after_data JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO roles(code,name) VALUES
 ('CUSTOMER','Customer'),('ADMIN','Administrator'),('STAFF','Staff')
ON CONFLICT (code) DO NOTHING;
