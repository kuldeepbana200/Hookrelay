
-- =========================================================
-- HookRelay
-- V4: Events and Idempotency
-- Database: PostgreSQL 17
-- =========================================================

-- ---------------------------------------------------------
-- 1. EVENTS
-- ---------------------------------------------------------

CREATE TABLE events (
                        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                        application_id UUID NOT NULL,
                        event_type_id UUID NOT NULL,

                        payload JSONB NOT NULL,

                        created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                        CONSTRAINT fk_events_application
                            FOREIGN KEY (application_id)
                                REFERENCES applications(id)
                                ON DELETE RESTRICT,

    -- Ensures the event type belongs to this application.
                        CONSTRAINT fk_events_event_type
                            FOREIGN KEY (application_id, event_type_id)
                                REFERENCES event_types(application_id, id)
                                ON DELETE RESTRICT,

                        CONSTRAINT chk_events_payload_object
                            CHECK (jsonb_typeof(payload) = 'object'),

    -- Required for application-scoped composite references.
                        CONSTRAINT uk_events_application_id
                            UNIQUE (application_id, id)
);

CREATE INDEX idx_events_application_created
    ON events(application_id, created_at DESC);

CREATE INDEX idx_events_event_type
    ON events(event_type_id);


-- ---------------------------------------------------------
-- 2. EVENT IDEMPOTENCY
-- ---------------------------------------------------------

CREATE TABLE event_idempotency (
                                   application_id UUID NOT NULL,
                                   idempotency_key VARCHAR(255) NOT NULL,
                                   event_id UUID NOT NULL,

                                   created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
                                   expires_at TIMESTAMPTZ NOT NULL,

                                   CONSTRAINT pk_event_idempotency
                                       PRIMARY KEY (application_id, idempotency_key),

    -- The referenced event must belong to this application.
                                   CONSTRAINT fk_event_idempotency_event
                                       FOREIGN KEY (application_id, event_id)
                                           REFERENCES events(application_id, id)
                                           ON DELETE RESTRICT,

                                   CONSTRAINT chk_event_idempotency_key
                                       CHECK (
                                           LENGTH(BTRIM(idempotency_key)) > 0
                                               AND LENGTH(idempotency_key) <= 255
                                           ),

                                   CONSTRAINT chk_event_idempotency_expiry
                                       CHECK (expires_at > created_at),

    -- One idempotency reservation per event.
                                   CONSTRAINT uk_event_idempotency_event
                                       UNIQUE (application_id, event_id)
);

-- Supports efficient cleanup of expired reservations.
CREATE INDEX idx_event_idempotency_expires
    ON event_idempotency(expires_at);
