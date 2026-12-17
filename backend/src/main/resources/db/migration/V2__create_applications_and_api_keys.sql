
-- =========================================================
-- HookRelay
-- V2: Applications and API Keys
-- Database: PostgreSQL 17
-- =========================================================

CREATE TABLE applications (
                              id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                              organization_id UUID NOT NULL,
                              name VARCHAR(120) NOT NULL,
                              description VARCHAR(500),

                              status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',

                              created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
                              updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                              CONSTRAINT fk_applications_organization
                                  FOREIGN KEY (organization_id)
                                      REFERENCES organizations(id)
                                      ON DELETE RESTRICT,

                              CONSTRAINT chk_applications_name
                                  CHECK (
                                      LENGTH(BTRIM(name)) > 0
                                          AND LENGTH(name) <= 120
                                      ),

                              CONSTRAINT chk_applications_status
                                  CHECK (status IN ('ACTIVE', 'DISABLED')),

                              CONSTRAINT uk_applications_org_name
                                  UNIQUE (organization_id, name)
);

CREATE INDEX idx_applications_organization
    ON applications(organization_id);


CREATE TABLE api_keys (
                          id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                          application_id UUID NOT NULL,
                          name VARCHAR(100) NOT NULL,

    -- Public identifier used to locate a key.
    -- Never store the complete raw API key.
                          key_prefix VARCHAR(32) NOT NULL,

    -- SHA-256 hash of the raw, randomly generated API key.
                          key_hash CHAR(64) NOT NULL,

                          environment VARCHAR(10) NOT NULL DEFAULT 'TEST',

                          created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
                          expires_at TIMESTAMPTZ,
                          last_used_at TIMESTAMPTZ,
                          revoked_at TIMESTAMPTZ,

                          CONSTRAINT fk_api_keys_application
                              FOREIGN KEY (application_id)
                                  REFERENCES applications(id)
                                  ON DELETE RESTRICT,

                          CONSTRAINT chk_api_keys_name
                              CHECK (
                                  LENGTH(BTRIM(name)) > 0
                                      AND LENGTH(name) <= 100
                                  ),

                          CONSTRAINT chk_api_keys_prefix
                              CHECK (LENGTH(BTRIM(key_prefix)) > 0),

                          CONSTRAINT chk_api_keys_hash
                              CHECK (key_hash ~ '^[a-f0-9]{64}$'),

    CONSTRAINT chk_api_keys_environment
        CHECK (environment IN ('TEST', 'LIVE')),

    CONSTRAINT chk_api_keys_expiry
        CHECK (expires_at IS NULL OR expires_at > created_at)
);

-- A hash must identify exactly one API key.
CREATE UNIQUE INDEX uk_api_keys_hash
    ON api_keys(key_hash);

-- Helps locate a key using its public prefix.
CREATE INDEX idx_api_keys_prefix
    ON api_keys(key_prefix);

-- Helps retrieve all keys belonging to an application.
CREATE INDEX idx_api_keys_application
    ON api_keys(application_id);
