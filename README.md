# PropFlow by Brandwave Ad World

India-first multi-tenant real estate SaaS + white-label platform.

## Stack
Next.js, TypeScript, Tailwind-ready UI, Supabase PostgreSQL/Auth/Storage, Razorpay, WhatsApp Cloud API, OpenAI and Vercel.

## Local setup
1. Install Node.js 20+.
2. Run `npm install`.
3. Copy `.env.example` to `.env.local`.
4. Create a NEW Supabase project for PropFlow and add its project URL and anon key.
5. Run `npm run dev` and open http://localhost:3000.

## Security
Never commit secrets. Never expose the Supabase service-role key in browser code. Keep PropFlow in a separate Supabase project from LeadFlow. Every tenant-owned row must be protected by Row Level Security.

## Status
Phase 1 foundation. The dashboard is a UI starter; live authentication, persistent CRUD, messaging, payment processing, automations and production security review are subsequent milestones.
