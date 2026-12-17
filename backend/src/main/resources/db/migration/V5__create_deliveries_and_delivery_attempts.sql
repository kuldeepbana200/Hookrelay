
-- =========================================================
-- HookRelay
-- V5: Deliveries and Delivery Attempts
-- Database: PostgreSQL 17
-- =========================================================

-- ---------------------------------------------------------
-- 1. DELIVERIES
-- ---------------------------------------------------------

CREATE TABLE deliveries (
                            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                            application_id UUID NOT NULL,
                            event_id UUID NOT NULL,
                            endpoint_id UUID NOT NULL,

                            status VARCHAR(20) NOT NULL DEFAULT 'PENDING',

                            attempt_count INTEGER NOT NULL DEFAULT 0,
                            max_attempts INTEGER NOT NULL DEFAULT 5,

                            next_attempt_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Worker lease information.
                            locked_by VARCHAR(120),
                            locked_until TIMESTAMPTZ,

                            last_http_status INTEGER,
                            last_error TEXT,

                            created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
                            updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
                            completed_at TIMESTAMPTZ,

    -- Event must belong to this application.
                            CONSTRAINT fk_deliveries_event
                                FOREIGN KEY (application_id, event_id)
                                    REFERENCES events(application_id, id)
                                    ON DELETE RESTRICT,

    -- Endpoint must belong to this application.
                            CONSTRAINT fk_deliveries_endpoint
                                FOREIGN KEY (application_id, endpoint_id)
                                    REFERENCES endpoints(application_id, id)
                                    ON DELETE RESTRICT,

    -- One delivery per event and endpoint.
                            CONSTRAINT uk_deliveries_event_endpoint
                                UNIQUE (event_id, endpoint_id),

                            CONSTRAINT chk_deliveries_status
                                CHECK (
                                    status IN (
                                               'PENDING',
                                               'PROCESSING',
                                               'SUCCEEDED',
                                               'FAILED'
                                        )
                                    ),

                            CONSTRAINT chk_deliveries_attempt_count
                                CHECK (attempt_count >= 0),

                            CONSTRAINT chk_deliveries_max_attempts
                                CHECK (max_attempts > 0),

                            CONSTRAINT chk_deliveries_attempt_limit
                                CHECK (attempt_count <= max_attempts),

                            CONSTRAINT chk_deliveries_http_status
                                CHECK (
                                    last_http_status IS NULL
                                        OR last_http_status BETWEEN 100 AND 599
                                    ),

    -- A processing delivery must have an active lease.
                            CONSTRAINT chk_deliveries_processing_lease
                                CHECK (
                                    (
                                        status = 'PROCESSING'
                                            AND locked_by IS NOT NULL
                                            AND locked_until IS NOT NULL
                                        )
                                        OR
                                    (
                                        status <> 'PROCESSING'
                                            AND locked_by IS NULL
                                            AND locked_until IS NULL
                                        )
                                    ),

                            CONSTRAINT chk_deliveries_completion
                                CHECK (
                                    (status IN ('SUCCEEDED', 'FAILED'))
                                        = (completed_at IS NOT NULL)
                                    )
);

-- Efficiently find deliveries waiting to be processed.
CREATE INDEX idx_deliveries_pending_queue
    ON deliveries(next_attempt_at, created_at)
    WHERE status = 'PENDING';

-- Efficiently recover deliveries with expired worker leases.
CREATE INDEX idx_deliveries_expired_leases
    ON deliveries(locked_until)
    WHERE status = 'PROCESSING';

-- Retrieve deliveries belonging to an event.
CREATE INDEX idx_deliveries_event
    ON deliveries(event_id);

-- Retrieve deliveries belonging to an endpoint.
CREATE INDEX idx_deliveries_endpoint
    ON deliveries(endpoint_id);

-- Retrieve delivery history for an application.
CREATE INDEX idx_deliveries_application_created
    ON deliveries(application_id, created_at DESC);


-- ---------------------------------------------------------
-- 2. DELIVERY ATTEMPTS
-- ---------------------------------------------------------

CREATE TABLE delivery_attempts (
                                   id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                                   delivery_id UUID NOT NULL,

                                   attempt_number INTEGER NOT NULL,

                                   http_status INTEGER,
                                   response_body TEXT,
                                   error_message VARCHAR(2000),

                                   duration_ms BIGINT,

                                   started_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
                                   completed_at TIMESTAMPTZ,

                                   CONSTRAINT fk_delivery_attempts_delivery
                                       FOREIGN KEY (delivery_id)
                                           REFERENCES deliveries(id)
                                           ON DELETE RESTRICT,

                                   CONSTRAINT uk_delivery_attempts_number
                                       UNIQUE (delivery_id, attempt_number),

                                   CONSTRAINT chk_delivery_attempts_number
                                       CHECK (attempt_number > 0),

                                   CONSTRAINT chk_delivery_attempts_http_status
                                       CHECK (
                                           http_status IS NULL
                                               OR http_status BETWEEN 100 AND 599
                                           ),

                                   CONSTRAINT chk_delivery_attempts_duration
                                       CHECK (duration_ms IS NULL OR duration_ms >= 0),

                                   CONSTRAINT chk_delivery_attempts_response_size
                                       CHECK (
                                           response_body IS NULL
                                               OR LENGTH(response_body) <= 10000
                                           ),

                                   CONSTRAINT chk_delivery_attempts_completion
                                       CHECK (
                                           completed_at IS NULL
                                               OR completed_at >= started_at
                                           )
);

-- Retrieve attempt history in chronological order.
CREATE INDEX idx_delivery_attempts_delivery
    ON delivery_attempts(delivery_id, attempt_number);
