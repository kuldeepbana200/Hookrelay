
-- =========================================================
-- HookRelay
-- V1: Create identity and organization tables
-- Database: PostgreSQL 17
-- =========================================================

-- ---------------------------------------------------------
-- 1. USERS
-- Global user identity.
-- One user can belong to multiple organizations.
-- ---------------------------------------------------------

CREATE TABLE users (
                       id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                       email VARCHAR(320) NOT NULL,

                       password_hash VARCHAR(255) NOT NULL,

                       status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',

                       created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                       updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                       CONSTRAINT chk_users_email_normalized
                           CHECK (email = LOWER(BTRIM(email))),

                       CONSTRAINT chk_users_status
                           CHECK (status IN ('ACTIVE', 'DISABLED'))
);

-- Email uniqueness is case-insensitive.
CREATE UNIQUE INDEX uk_users_email
    ON users (LOWER(email));


-- ---------------------------------------------------------
-- 2. ORGANIZATIONS
-- Each organization represents a tenant.
-- ---------------------------------------------------------

CREATE TABLE organizations (
                               id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

                               name VARCHAR(120) NOT NULL,

                               created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                               updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                               CONSTRAINT chk_organizations_name
                                   CHECK (
                                       LENGTH(BTRIM(name)) > 0
                                           AND LENGTH(name) <= 120
                                       )
);


-- ---------------------------------------------------------
-- 3. ORGANIZATION MEMBERS
-- Connects global users to organizations.
-- A user can belong to multiple organizations.
-- ---------------------------------------------------------

CREATE TABLE organization_members (
                                      organization_id UUID NOT NULL,

                                      user_id UUID NOT NULL,

                                      role VARCHAR(20) NOT NULL DEFAULT 'MEMBER',

                                      joined_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

                                      CONSTRAINT pk_organization_members
                                          PRIMARY KEY (organization_id, user_id),

                                      CONSTRAINT fk_org_members_organization
                                          FOREIGN KEY (organization_id)
                                              REFERENCES organizations(id)
                                              ON DELETE CASCADE,

                                      CONSTRAINT fk_org_members_user
                                          FOREIGN KEY (user_id)
                                              REFERENCES users(id)
                                              ON DELETE RESTRICT,

                                      CONSTRAINT chk_organization_members_role
                                          CHECK (role IN ('OWNER', 'ADMIN', 'MEMBER'))
);


-- ---------------------------------------------------------
-- 4. INDEXES
-- Optimize user membership lookups.
-- The composite primary key already indexes
-- organization_id first.
-- ---------------------------------------------------------

CREATE INDEX idx_organization_members_user
    ON organization_members(user_id);


-- =========================================================
-- END OF V1 MIGRATION
-- =========================================================
