-- Initialize core tables for tenants, tenant_countries, tenant_settings, olts, users, email verification
-- Run with your migration tool. Make sure pgcrypto extension is available for gen_random_uuid() or replace with uuid_generate_v4()

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Users (minimal)
CREATE TABLE IF NOT EXISTS users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text NOT NULL UNIQUE,
  name text,
  password_hash text NOT NULL,
  tenant_id uuid,
  roles text[] DEFAULT ARRAY['CUSTOMER']::text[],
  email_verified boolean DEFAULT false,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_tenant_id ON users(tenant_id);

-- Tenants
CREATE TABLE IF NOT EXISTS tenants (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  slug text UNIQUE NOT NULL,
  owner_user_id uuid,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_tenants_slug ON tenants(slug);
CREATE INDEX IF NOT EXISTS idx_tenants_owner_user_id ON tenants(owner_user_id);

-- Tenant countries (multi-country mapping)
CREATE TABLE IF NOT EXISTS tenant_countries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES tenants(id) ON DELETE CASCADE,
  country_code varchar(3) NOT NULL,
  currency_code varchar(3) NOT NULL,
  tax_rate numeric DEFAULT 0,
  default_country boolean DEFAULT false,
  created_at timestamptz DEFAULT now(),
  UNIQUE (tenant_id, country_code)
);

CREATE INDEX IF NOT EXISTS idx_tenant_countries_tenant ON tenant_countries(tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_countries_country_code ON tenant_countries(country_code);

-- Tenant settings (JSONB for flexibility)
CREATE TABLE IF NOT EXISTS tenant_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES tenants(id) ON DELETE CASCADE,
  settings jsonb NOT NULL DEFAULT '{}'::jsonb,
  feature_flags jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  updated_by uuid
);

CREATE INDEX IF NOT EXISTS idx_tenant_settings_tenant ON tenant_settings(tenant_id);
CREATE UNIQUE INDEX IF NOT EXISTS idx_tenant_settings_unique_tenant ON tenant_settings(tenant_id);

-- OLTs
CREATE TABLE IF NOT EXISTS olts (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES tenants(id) ON DELETE CASCADE,
  vendor varchar(64) NOT NULL,
  name text,
  host text NOT NULL,
  port integer,
  api_type varchar(32) DEFAULT 'ssh',
  credentials jsonb,
  region varchar(64),
  management_url text,
  enabled boolean DEFAULT true,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_olts_tenant ON olts(tenant_id);
CREATE INDEX IF NOT EXISTS idx_olts_host ON olts(host);
CREATE INDEX IF NOT EXISTS idx_olts_enabled ON olts(enabled);

-- Email verification tokens
CREATE TABLE IF NOT EXISTS email_verification_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid REFERENCES users(id) ON DELETE CASCADE,
  token varchar(128) NOT NULL UNIQUE,
  expires_at timestamptz NOT NULL,
  used boolean DEFAULT false,
  created_at timestamptz DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_email_verification_user ON email_verification_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_email_verification_token ON email_verification_tokens(token);
CREATE INDEX IF NOT EXISTS idx_email_verification_expires_at ON email_verification_tokens(expires_at);
