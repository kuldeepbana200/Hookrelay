
-- =========================================================
-- HookRelay
-- V6: Audit Logs
-- Database: PostgreSQL 17
-- =========================================================

-- ---------------------------------------------------------
-- 1. AUDIT LOGS
-- ---------------------------------------------------------

CREATE TABLE audit_logs (
                            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                            organization_id UUID NOT NULL,
                            actor_user_id UUID,

                            action VARCHAR(100) NOT NULL,
                            resource_type VARCHAR(80),
                            resource_id UUID,

                            metadata JSONB NOT NULL DEFAULT '{}'::jsonb,

                            created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                            CONSTRAINT fk_audit_logs_organization
                                FOREIGN KEY (organization_id)
                                    REFERENCES organizations(id)
                                    ON DELETE RESTRICT,

    -- If an actor is provided, they must belong to this organization.
    -- NULL actor_user_id is allowed for system-generated events.
                            CONSTRAINT fk_audit_logs_actor_membership
                                FOREIGN KEY (organization_id, actor_user_id)
                                    REFERENCES organization_members(organization_id, user_id)
                                    ON DELETE RESTRICT,

                            CONSTRAINT chk_audit_logs_action
                                CHECK (
                                    LENGTH(BTRIM(action)) > 0
                                        AND LENGTH(action) <= 100
                                    ),

                            CONSTRAINT chk_audit_logs_resource
                                CHECK (
                                    (resource_type IS NULL AND resource_id IS NULL)
                                        OR
                                    (
                                        resource_type IS NOT NULL
                                            AND resource_id IS NOT NULL
                                            AND LENGTH(BTRIM(resource_type)) > 0
                                            AND LENGTH(resource_type) <= 80
                                        )
                                    ),

                            CONSTRAINT chk_audit_logs_metadata
                                CHECK (jsonb_typeof(metadata) = 'object')
);

-- Retrieve an organization's audit history.
CREATE INDEX idx_audit_logs_organization_created
    ON audit_logs(organization_id, created_at DESC);

-- Retrieve actions performed by a particular user.
CREATE INDEX idx_audit_logs_actor_created
    ON audit_logs(actor_user_id, created_at DESC)
    WHERE actor_user_id IS NOT NULL;

-- Retrieve history for a particular resource.
CREATE INDEX idx_audit_logs_resource
    ON audit_logs(organization_id, resource_type, resource_id)
    WHERE resource_id IS NOT NULL;


-- ---------------------------------------------------------
-- 2. APPEND-ONLY PROTECTION
-- ---------------------------------------------------------

CREATE OR REPLACE FUNCTION prevent_audit_log_mutation()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    RAISE EXCEPTION
        'Audit logs are append-only. UPDATE, DELETE and TRUNCATE are prohibited.';
END;
$$;

CREATE TRIGGER trg_audit_logs_no_update_delete
    BEFORE UPDATE OR DELETE ON audit_logs
    FOR EACH ROW
    EXECUTE FUNCTION prevent_audit_log_mutation();

CREATE TRIGGER trg_audit_logs_no_truncate
    BEFORE TRUNCATE ON audit_logs
    FOR EACH STATEMENT
    EXECUTE FUNCTION prevent_audit_log_mutation();
