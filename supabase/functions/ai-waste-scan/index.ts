import { createHandler, DEFAULT_GEMINI_MODEL } from './handler.ts';

// The handler verifies Clerk JWT signatures itself. No client-supplied identity
// or Supabase publishable key is accepted as authentication.
Deno.serve(createHandler({
  clerkIssuer: Deno.env.get('CLERK_JWT_ISSUER') ?? '',
  allowedOrigins: (Deno.env.get('AI_ALLOWED_ORIGINS') ?? '').split(',').filter(Boolean),
  authorizedParties: (Deno.env.get('CLERK_AUTHORIZED_PARTIES') ?? '').split(',').filter(Boolean),
  clerkAudience: Deno.env.get('CLERK_JWT_AUDIENCE') || undefined,
  supabaseUrl: Deno.env.get('SUPABASE_URL') ?? '',
  serviceRoleKey: Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '',
  geminiApiKey: Deno.env.get('GEMINI_API_KEY') ?? '',
  geminiModel: Deno.env.get('GEMINI_MODEL') || DEFAULT_GEMINI_MODEL,
}));
