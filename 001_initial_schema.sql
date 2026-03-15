-- ============================================================
-- KGP-Startups & Talent — Supabase Schema
-- ============================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- ============================================================
-- ENUM TYPES
-- ============================================================

CREATE TYPE user_role AS ENUM ('student', 'founder', 'both');

CREATE TYPE industry_type AS ENUM (
  'EdTech', 'FinTech', 'DeepTech', 'HealthTech', 'AgriTech',
  'CleanTech', 'SaaS', 'Consumer', 'Hardware', 'AI/ML', 'Other'
);

CREATE TYPE job_role_type AS ENUM ('Tech', 'Product', 'Marketing', 'Core', 'Design', 'Finance', 'Operations');

CREATE TYPE job_type AS ENUM ('Internship', 'Full-Time', 'Part-Time', 'Contract');

CREATE TYPE application_status AS ENUM ('pending', 'reviewed', 'shortlisted', 'rejected', 'hired');

CREATE TYPE startup_stage AS ENUM ('Idea', 'MVP', 'Early-Traction', 'Scaling', 'Profitable');

-- ============================================================
-- USERS TABLE
-- ============================================================

CREATE TABLE users (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  email           TEXT UNIQUE NOT NULL CHECK (email LIKE '%@iitkgp.ac.in'),
  full_name       TEXT NOT NULL,
  roll_number     TEXT,                   -- e.g. 22CS10045
  department      TEXT,                   -- e.g. Computer Science
  graduation_year INT CHECK (graduation_year BETWEEN 2020 AND 2035),
  role            user_role NOT NULL DEFAULT 'student',
  avatar_url      TEXT,
  bio             TEXT,
  linkedin_url    TEXT,
  github_url      TEXT,
  resume_url      TEXT,                   -- Stored in Supabase Storage
  skills          TEXT[] DEFAULT '{}',    -- e.g. ["React", "Python", "ML"]
  is_verified     BOOLEAN DEFAULT FALSE,  -- Email verified via Supabase Auth
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- STARTUPS TABLE
-- ============================================================

CREATE TABLE startups (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  founder_id      UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name            TEXT NOT NULL,
  slug            TEXT UNIQUE NOT NULL,   -- URL-friendly name, e.g. "agribot-solutions"
  tagline         TEXT NOT NULL,          -- One-liner
  description     TEXT NOT NULL,          -- Full pitch / about
  logo_url        TEXT,
  banner_url      TEXT,
  industry        industry_type NOT NULL,
  stage           startup_stage NOT NULL DEFAULT 'Idea',
  tech_stack      TEXT[] DEFAULT '{}',    -- e.g. ["React", "Node.js", "PostgreSQL"]
  founded_year    INT,
  team_size       INT DEFAULT 1,
  website_url     TEXT,
  linkedin_url    TEXT,
  twitter_url     TEXT,
  github_url      TEXT,
  pitch_deck_url  TEXT,                   -- PDF in Supabase Storage
  is_hiring       BOOLEAN DEFAULT FALSE,  -- Quick filter flag
  is_published    BOOLEAN DEFAULT FALSE,  -- Draft vs live
  view_count      INT DEFAULT 0,
  created_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW()
);

-- Startup team members (co-founders, key hires)
CREATE TABLE startup_members (
  id          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  startup_id  UUID NOT NULL REFERENCES startups(id) ON DELETE CASCADE,
  user_id     UUID REFERENCES users(id) ON DELETE SET NULL,
  name        TEXT NOT NULL,
  role        TEXT NOT NULL,             -- e.g. "CTO", "Lead Designer"
  avatar_url  TEXT,
  linkedin_url TEXT,
  is_founder  BOOLEAN DEFAULT FALSE,
  created_at  TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- JOBS TABLE
-- ============================================================

CREATE TABLE jobs (
  id                UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  startup_id        UUID NOT NULL REFERENCES startups(id) ON DELETE CASCADE,
  posted_by         UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title             TEXT NOT NULL,         -- e.g. "Frontend Developer Intern"
  description       TEXT NOT NULL,         -- Full JD
  role_type         job_role_type NOT NULL,
  job_type          job_type NOT NULL,
  location          TEXT DEFAULT 'Remote', -- Remote / IIT KGP Campus / Hybrid
  stipend_min       INT,                   -- Monthly in INR (nullable = unpaid/equity)
  stipend_max       INT,
  currency          TEXT DEFAULT 'INR',
  duration          TEXT,                  -- e.g. "3 months", "6 months"
  openings          INT DEFAULT 1,
  skills_required   TEXT[] DEFAULT '{}',   -- e.g. ["Python", "ML"]
  perks             TEXT[] DEFAULT '{}',   -- e.g. ["PPO", "Certificate", "Flexible hours"]
  apply_by          DATE,                  -- Deadline
  is_active         BOOLEAN DEFAULT TRUE,
  application_count INT DEFAULT 0,
  created_at        TIMESTAMPTZ DEFAULT NOW(),
  updated_at        TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================================
-- APPLICATIONS TABLE
-- ============================================================

CREATE TABLE applications (
  id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  job_id          UUID NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
  applicant_id    UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  startup_id      UUID NOT NULL REFERENCES startups(id) ON DELETE CASCADE,
  resume_url      TEXT NOT NULL,           -- Snapshot of resume at time of apply
  cover_letter    TEXT,
  status          application_status DEFAULT 'pending',
  notes           TEXT,                    -- Founder's private notes
  applied_at      TIMESTAMPTZ DEFAULT NOW(),
  updated_at      TIMESTAMPTZ DEFAULT NOW(),
  UNIQUE(job_id, applicant_id)             -- One application per job per student
);

-- ============================================================
-- SAVED ITEMS (Bookmarks)
-- ============================================================

CREATE TABLE saved_startups (
  user_id    UUID REFERENCES users(id) ON DELETE CASCADE,
  startup_id UUID REFERENCES startups(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  PRIMARY KEY (user_id, startup_id)
);

CREATE TABLE saved_jobs (
  user_id    UUID REFERENCES users(id) ON DELETE CASCADE,
  job_id     UUID REFERENCES jobs(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  PRIMARY KEY (user_id, job_id)
);

-- ============================================================
-- INDEXES
-- ============================================================

CREATE INDEX idx_startups_founder    ON startups(founder_id);
CREATE INDEX idx_startups_industry   ON startups(industry);
CREATE INDEX idx_startups_is_hiring  ON startups(is_hiring) WHERE is_hiring = TRUE;
CREATE INDEX idx_startups_published  ON startups(is_published) WHERE is_published = TRUE;
CREATE INDEX idx_startups_tech_stack ON startups USING GIN(tech_stack);
CREATE INDEX idx_jobs_startup        ON jobs(startup_id);
CREATE INDEX idx_jobs_role_type      ON jobs(role_type);
CREATE INDEX idx_jobs_active         ON jobs(is_active) WHERE is_active = TRUE;
CREATE INDEX idx_jobs_skills         ON jobs USING GIN(skills_required);
CREATE INDEX idx_applications_job    ON applications(job_id);
CREATE INDEX idx_applications_user   ON applications(applicant_id);
CREATE INDEX idx_users_email         ON users(email);

-- Full-text search on startups
CREATE INDEX idx_startups_fts ON startups
  USING GIN(to_tsvector('english', name || ' ' || tagline || ' ' || description));

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================

ALTER TABLE users           ENABLE ROW LEVEL SECURITY;
ALTER TABLE startups        ENABLE ROW LEVEL SECURITY;
ALTER TABLE startup_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE jobs            ENABLE ROW LEVEL SECURITY;
ALTER TABLE applications    ENABLE ROW LEVEL SECURITY;
ALTER TABLE saved_startups  ENABLE ROW LEVEL SECURITY;
ALTER TABLE saved_jobs      ENABLE ROW LEVEL SECURITY;

-- Users: read own profile, update own profile
CREATE POLICY "Users can read all profiles"    ON users FOR SELECT USING (true);
CREATE POLICY "Users can update own profile"   ON users FOR UPDATE USING (auth.uid() = id);

-- Startups: anyone can read published ones; founder manages their own
CREATE POLICY "Anyone can view published startups" ON startups FOR SELECT USING (is_published = true);
CREATE POLICY "Founders can manage own startup"    ON startups FOR ALL USING (auth.uid() = founder_id);

-- Jobs: anyone reads active; founder manages their own
CREATE POLICY "Anyone can view active jobs"    ON jobs FOR SELECT USING (is_active = true);
CREATE POLICY "Founders can manage own jobs"   ON jobs FOR ALL
  USING (auth.uid() = posted_by);

-- Applications: student sees own; founder sees for their startup
CREATE POLICY "Students can manage own applications" ON applications FOR ALL
  USING (auth.uid() = applicant_id);
CREATE POLICY "Founders can view applications for their startups" ON applications FOR SELECT
  USING (auth.uid() IN (SELECT founder_id FROM startups WHERE id = startup_id));
CREATE POLICY "Founders can update application status" ON applications FOR UPDATE
  USING (auth.uid() IN (SELECT founder_id FROM startups WHERE id = startup_id));

-- ============================================================
-- TRIGGERS: updated_at auto-refresh
-- ============================================================

CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_users_updated_at        BEFORE UPDATE ON users        FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_startups_updated_at     BEFORE UPDATE ON startups     FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_jobs_updated_at         BEFORE UPDATE ON jobs         FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trg_applications_updated_at BEFORE UPDATE ON applications FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- Increment application count on insert
CREATE OR REPLACE FUNCTION increment_application_count()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE jobs SET application_count = application_count + 1 WHERE id = NEW.job_id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_application_count
  AFTER INSERT ON applications
  FOR EACH ROW EXECUTE FUNCTION increment_application_count();
