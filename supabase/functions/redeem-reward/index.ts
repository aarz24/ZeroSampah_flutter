import {createRedemptionHandler} from './handler.ts';
Deno.serve(createRedemptionHandler({
  issuer:Deno.env.get('CLERK_JWT_ISSUER')??'',
  parties:(Deno.env.get('CLERK_AUTHORIZED_PARTIES')??'').split(',').filter(Boolean),
  origins:(Deno.env.get('AI_ALLOWED_ORIGINS')??'').split(',').filter(Boolean),
  supabaseUrl:Deno.env.get('SUPABASE_URL')??'',
  anonKey:Deno.env.get('SUPABASE_ANON_KEY')??'',
}));
