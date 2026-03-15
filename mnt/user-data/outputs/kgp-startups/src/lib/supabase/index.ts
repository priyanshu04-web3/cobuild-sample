// src/lib/supabase/client.ts
// Browser-side Supabase client (for React components)

import { createBrowserClient } from '@supabase/ssr'

export function createClient() {
  return createBrowserClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!
  )
}

// ─────────────────────────────────────────────
// src/lib/supabase/server.ts
// Server-side Supabase client (for API routes & server components)

import { createServerClient } from '@supabase/ssr'
import { cookies } from 'next/headers'

export async function createServerSupabaseClient() {
  const cookieStore = await cookies()
  return createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      cookies: {
        getAll() { return cookieStore.getAll() },
        setAll(cookiesToSet) {
          cookiesToSet.forEach(({ name, value, options }) =>
            cookieStore.set(name, value, options)
          )
        },
      },
    }
  )
}

// ─────────────────────────────────────────────
// src/lib/supabase/middleware.ts
// Next.js middleware for session refresh + KGP email guard

import { createServerClient } from '@supabase/ssr'
import { NextResponse, type NextRequest } from 'next/server'

const PROTECTED_ROUTES = ['/dashboard', '/api/jobs', '/api/applications', '/api/recruiter']
const KGP_DOMAIN = 'iitkgp.ac.in'

export async function updateSession(request: NextRequest) {
  let supabaseResponse = NextResponse.next({ request })

  const supabase = createServerClient(
    process.env.NEXT_PUBLIC_SUPABASE_URL!,
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY!,
    {
      cookies: {
        getAll() { return request.cookies.getAll() },
        setAll(cookiesToSet) {
          cookiesToSet.forEach(({ name, value, options }) => {
            request.cookies.set(name, value)
            supabaseResponse.cookies.set(name, value, options)
          })
        },
      },
    }
  )

  const { data: { user } } = await supabase.auth.getUser()

  // Redirect to login if accessing protected routes without session
  const isProtected = PROTECTED_ROUTES.some(r => request.nextUrl.pathname.startsWith(r))
  if (isProtected && !user) {
    return NextResponse.redirect(new URL('/login', request.url))
  }

  // Enforce KGP email domain
  if (user && !user.email?.endsWith(`@${KGP_DOMAIN}`)) {
    await supabase.auth.signOut()
    return NextResponse.redirect(new URL('/login?error=non_kgp_email', request.url))
  }

  return supabaseResponse
}

// ─────────────────────────────────────────────
// src/app/api/auth/signup/route.ts
// Custom signup endpoint with KGP email validation

import { NextRequest, NextResponse } from 'next/server'
import { createServerSupabaseClient } from '@/lib/supabase/server'

export async function POST(request: NextRequest) {
  const { email, password, full_name, role } = await request.json()

  // 1. Validate KGP email
  if (!email?.endsWith('@iitkgp.ac.in')) {
    return NextResponse.json(
      { data: null, error: 'Only @iitkgp.ac.in email addresses are allowed.', code: 'NON_KGP_EMAIL' },
      { status: 422 }
    )
  }

  const supabase = await createServerSupabaseClient()

  // 2. Create Supabase Auth user
  const { data: authData, error: authError } = await supabase.auth.signUp({
    email,
    password,
    options: {
      emailRedirectTo: `${process.env.NEXT_PUBLIC_SITE_URL}/auth/callback`,
      data: { full_name, role }
    }
  })

  if (authError) {
    return NextResponse.json({ data: null, error: authError.message }, { status: 400 })
  }

  // 3. Insert into users table
  if (authData.user) {
    const { error: dbError } = await supabase.from('users').insert({
      id: authData.user.id,
      email,
      full_name,
      role: role || 'student',
    })

    if (dbError) {
      return NextResponse.json({ data: null, error: dbError.message }, { status: 500 })
    }
  }

  return NextResponse.json({ data: authData, error: null }, { status: 201 })
}

// ─────────────────────────────────────────────
// .env.local.example

/*
NEXT_PUBLIC_SUPABASE_URL=https://your-project.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=your-anon-key
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key   # Server only, never expose
NEXT_PUBLIC_SITE_URL=http://localhost:3000
*/
