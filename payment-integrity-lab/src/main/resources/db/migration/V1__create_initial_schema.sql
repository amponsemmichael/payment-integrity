
-- V1__create_initial_schema.sql

-- 1. STUDENTS
CREATE TABLE students (
    id UUID PRIMARY KEY,
    student_number VARCHAR(50) NOT NULL UNIQUE,
    outstanding_balance NUMERIC(12, 2) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_student_balance
        CHECK (outstanding_balance >= 0)
);


-- 2. PAYMENTS
CREATE TABLE payments (
    id UUID PRIMARY KEY,
    student_id UUID NOT NULL,
    provider VARCHAR(30) NOT NULL,
    provider_reference VARCHAR(100) NOT NULL,
    amount NUMERIC(12, 2) NOT NULL,
    status VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_payment_student
        FOREIGN KEY (student_id)
        REFERENCES students(id),

    CONSTRAINT uq_provider_reference
        UNIQUE (provider, provider_reference),

    CONSTRAINT chk_payment_amount
        CHECK (amount > 0),

    CONSTRAINT chk_payment_status
        CHECK (status IN ('PENDING', 'CONFIRMED', 'FAILED')),

    -- Supports a composite foreign key from ledger_entries.
    CONSTRAINT uq_payment_id_student
        UNIQUE (id, student_id)
);


-- 3. LEDGER ENTRIES
CREATE TABLE ledger_entries (
    id UUID PRIMARY KEY,
    payment_id UUID NOT NULL,
    student_id UUID NOT NULL,
    entry_type VARCHAR(30) NOT NULL,
    amount NUMERIC(12, 2) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT fk_ledger_payment_student
        FOREIGN KEY (payment_id, student_id)
        REFERENCES payments(id, student_id),

    CONSTRAINT uq_ledger_payment
        UNIQUE (payment_id),

    CONSTRAINT chk_ledger_amount
        CHECK (amount > 0),

    CONSTRAINT chk_ledger_entry_type
        CHECK (entry_type IN ('PAYMENT_CREDIT'))
);


-- 4. OUTBOX EVENTS
CREATE TABLE outbox_events (
    id UUID PRIMARY KEY,
    event_type VARCHAR(100) NOT NULL,
    aggregate_id UUID NOT NULL,
    payload JSONB NOT NULL,
    attempt_count INTEGER NOT NULL DEFAULT 0,
    next_attempt_at TIMESTAMPTZ,
    published_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_outbox_attempt_count
        CHECK (attempt_count >= 0)
);


-- 5. INDEXES
CREATE INDEX idx_payments_student_created
    ON payments(student_id, created_at DESC);

CREATE INDEX idx_ledger_student_created
    ON ledger_entries(student_id, created_at DESC);

CREATE INDEX idx_outbox_pending
    ON outbox_events(created_at)
    WHERE published_at IS NULL;
