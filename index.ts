// ============================================================
// KGP-Startups & Talent — TypeScript Types
// ============================================================

export type UserRole = 'student' | 'founder' | 'both'
export type IndustryType = 'EdTech' | 'FinTech' | 'DeepTech' | 'HealthTech' | 'AgriTech' | 'CleanTech' | 'SaaS' | 'Consumer' | 'Hardware' | 'AI/ML' | 'Other'
export type JobRoleType = 'Tech' | 'Product' | 'Marketing' | 'Core' | 'Design' | 'Finance' | 'Operations'
export type JobType = 'Internship' | 'Full-Time' | 'Part-Time' | 'Contract'
export type ApplicationStatus = 'pending' | 'reviewed' | 'shortlisted' | 'rejected' | 'hired'
export type StartupStage = 'Idea' | 'MVP' | 'Early-Traction' | 'Scaling' | 'Profitable'

export interface User {
  id: string
  email: string
  full_name: string
  roll_number?: string
  department?: string
  graduation_year?: number
  role: UserRole
  avatar_url?: string
  bio?: string
  linkedin_url?: string
  github_url?: string
  resume_url?: string
  skills: string[]
  is_verified: boolean
  created_at: string
  updated_at: string
}

export interface Startup {
  id: string
  founder_id: string
  name: string
  slug: string
  tagline: string
  description: string
  logo_url?: string
  banner_url?: string
  industry: IndustryType
  stage: StartupStage
  tech_stack: string[]
  founded_year?: number
  team_size: number
  website_url?: string
  linkedin_url?: string
  twitter_url?: string
  github_url?: string
  pitch_deck_url?: string
  is_hiring: boolean
  is_published: boolean
  view_count: number
  created_at: string
  updated_at: string
  // Joined
  founder?: User
  members?: StartupMember[]
  jobs?: Job[]
}

export interface StartupMember {
  id: string
  startup_id: string
  user_id?: string
  name: string
  role: string
  avatar_url?: string
  linkedin_url?: string
  is_founder: boolean
  created_at: string
}

export interface Job {
  id: string
  startup_id: string
  posted_by: string
  title: string
  description: string
  role_type: JobRoleType
  job_type: JobType
  location: string
  stipend_min?: number
  stipend_max?: number
  currency: string
  duration?: string
  openings: number
  skills_required: string[]
  perks: string[]
  apply_by?: string
  is_active: boolean
  application_count: number
  created_at: string
  updated_at: string
  // Joined
  startup?: Startup
}

export interface Application {
  id: string
  job_id: string
  applicant_id: string
  startup_id: string
  resume_url: string
  cover_letter?: string
  status: ApplicationStatus
  notes?: string
  applied_at: string
  updated_at: string
  // Joined
  job?: Job
  applicant?: User
  startup?: Startup
}

// API filter types
export interface StartupFilters {
  industry?: IndustryType | 'All'
  stage?: StartupStage | 'All'
  is_hiring?: boolean
  tech_stack?: string[]
  search?: string
  page?: number
  limit?: number
}

export interface JobFilters {
  role_type?: JobRoleType | 'All'
  job_type?: JobType | 'All'
  location?: string
  skills?: string[]
  search?: string
  startup_id?: string
  page?: number
  limit?: number
}

export interface ApiResponse<T> {
  data: T | null
  error: string | null
  count?: number
}
