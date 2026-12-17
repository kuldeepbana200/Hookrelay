
-- =========================================================
-- HookRelay
-- V3: Endpoints, Event Types and Subscriptions
-- Database: PostgreSQL 17
-- =========================================================

-- ---------------------------------------------------------
-- 1. ENDPOINTS
-- ---------------------------------------------------------

CREATE TABLE endpoints (
                           id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                           application_id UUID NOT NULL,

                           name VARCHAR(120) NOT NULL,
                           url TEXT NOT NULL,

    -- Encrypted signing secret. Encryption will be implemented
    -- in the application service layer.
                           signing_secret_encrypted TEXT NOT NULL,

                           status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',

                           created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
                           updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                           CONSTRAINT fk_endpoints_application
                               FOREIGN KEY (application_id)
                                   REFERENCES applications(id)
                                   ON DELETE RESTRICT,

                           CONSTRAINT chk_endpoints_name
                               CHECK (
                                   LENGTH(BTRIM(name)) > 0
                                       AND LENGTH(name) <= 120
                                   ),

                           CONSTRAINT chk_endpoints_url
                               CHECK (
                                   url ~* '^https?://'
),

    CONSTRAINT chk_endpoints_status
        CHECK (status IN ('ACTIVE', 'DISABLED')),

    -- Required for application-scoped composite foreign keys.
    CONSTRAINT uk_endpoints_application_id
        UNIQUE (application_id, id)
);

CREATE INDEX idx_endpoints_application
    ON endpoints(application_id);


-- ---------------------------------------------------------
-- 2. EVENT TYPES
-- ---------------------------------------------------------

CREATE TABLE event_types (
                             id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                             application_id UUID NOT NULL,

                             name VARCHAR(150) NOT NULL,
                             description VARCHAR(500),

                             created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                             CONSTRAINT fk_event_types_application
                                 FOREIGN KEY (application_id)
                                     REFERENCES applications(id)
                                     ON DELETE RESTRICT,

                             CONSTRAINT chk_event_types_name
                                 CHECK (
                                     LENGTH(BTRIM(name)) > 0
                                         AND name = LOWER(BTRIM(name))
                                     ),

                             CONSTRAINT uk_event_types_application_name
                                 UNIQUE (application_id, name),

    -- Required for application-scoped composite foreign keys.
                             CONSTRAINT uk_event_types_application_id
                                 UNIQUE (application_id, id)
);

CREATE INDEX idx_event_types_application
    ON event_types(application_id);


-- ---------------------------------------------------------
-- 3. SUBSCRIPTIONS
-- ---------------------------------------------------------

CREATE TABLE subscriptions (
                               application_id UUID NOT NULL,
                               endpoint_id UUID NOT NULL,
                               event_type_id UUID NOT NULL,

                               status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',

                               created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                               CONSTRAINT pk_subscriptions
                                   PRIMARY KEY (endpoint_id, event_type_id),

    -- Endpoint must belong to the specified application.
                               CONSTRAINT fk_subscriptions_endpoint
                                   FOREIGN KEY (application_id, endpoint_id)
                                       REFERENCES endpoints(application_id, id)
                                       ON DELETE RESTRICT,

    -- Event type must belong to that same application.
                               CONSTRAINT fk_subscriptions_event_type
                                   FOREIGN KEY (application_id, event_type_id)
                                       REFERENCES event_types(application_id, id)
                                       ON DELETE RESTRICT,

                               CONSTRAINT chk_subscriptions_status
                                   CHECK (status IN ('ACTIVE', 'DISABLED'))
);

CREATE INDEX idx_subscriptions_event_type
    ON subscriptions(event_type_id);

CREATE INDEX idx_subscriptions_application
    ON subscriptions(application_id);
