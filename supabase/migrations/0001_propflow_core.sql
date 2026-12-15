-- PropFlow: initial multi-tenant database foundation.
-- Run ONLY in the dedicated PropFlow Supabase project (not LeadFlow).
create extension if not exists pgcrypto;

create type public.member_role as enum ('owner','admin','manager','agent','finance','viewer');
create type public.lead_stage as enum ('new','contacted','qualified','site_visit','negotiation','booking','won','lost');
create type public.property_status as enum ('draft','available','reserved','sold','rented','inactive');

create table public.organizations (
 id uuid primary key default gen_random_uuid(), name text not null, slug text not null unique,
 legal_name text, phone text, email text, website text, logo_url text,
 brand_primary text not null default '#E98732', custom_domain text unique,
 white_label_enabled boolean not null default false, subscription_status text not null default 'trial',
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text, phone text, avatar_url text, created_at timestamptz not null default now()
);
create table public.memberships (
 id uuid primary key default gen_random_uuid(),
 organization_id uuid not null references public.organizations(id) on delete cascade,
 user_id uuid not null references public.profiles(id) on delete cascade,
 role public.member_role not null default 'agent', is_active boolean not null default true,
 created_at timestamptz not null default now(), unique(organization_id,user_id)
);
create table public.projects (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 name text not null, description text, project_type text not null default 'residential',
 rera_number text, rera_state text, address text, city text, state text, pincode text,
 status text not null default 'active', created_at timestamptz not null default now()
);
create table public.properties (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 project_id uuid references public.projects(id) on delete set null, title text not null, description text,
 property_type text not null, intent text not null default 'buy', status public.property_status not null default 'draft',
 price numeric(14,2), currency char(3) not null default 'INR', area_value numeric(12,2), area_unit text not null default 'sqft',
 bedrooms integer, bathrooms integer, address text, locality text, city text, state text, pincode text,
 rera_number text, assigned_to uuid references public.profiles(id) on delete set null,
 created_by uuid references public.profiles(id) on delete set null,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table public.property_media (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 property_id uuid not null references public.properties(id) on delete cascade, storage_path text not null,
 media_type text not null default 'image', sort_order integer not null default 0, created_at timestamptz not null default now()
);
create table public.leads (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 property_id uuid references public.properties(id) on delete set null, assigned_to uuid references public.profiles(id) on delete set null,
 full_name text not null, phone text, email text, source text not null default 'manual',
 stage public.lead_stage not null default 'new', intent text, budget_min numeric(14,2), budget_max numeric(14,2),
 preferred_city text, preferred_locality text, preferred_property_type text, notes text,
 consent_whatsapp boolean not null default false, consent_email boolean not null default false,
 next_follow_up_at timestamptz, created_by uuid references public.profiles(id) on delete set null,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index leads_org_stage_idx on public.leads(organization_id,stage);
create index leads_org_assignee_idx on public.leads(organization_id,assigned_to);
create index properties_org_status_idx on public.properties(organization_id,status);
create table public.lead_activities (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 lead_id uuid not null references public.leads(id) on delete cascade, actor_id uuid references public.profiles(id) on delete set null,
 activity_type text not null, body text, due_at timestamptz, completed_at timestamptz, created_at timestamptz not null default now()
);
create table public.site_visits (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 lead_id uuid not null references public.leads(id) on delete cascade, property_id uuid not null references public.properties(id) on delete cascade,
 assigned_agent uuid references public.profiles(id) on delete set null, scheduled_at timestamptz not null,
 status text not null default 'requested', customer_notes text, internal_notes text, created_at timestamptz not null default now()
);
create table public.bookings (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 lead_id uuid not null references public.leads(id) on delete restrict, property_id uuid not null references public.properties(id) on delete restrict,
 booking_reference text, booking_amount numeric(14,2) not null default 0, total_value numeric(14,2),
 status text not null default 'pending', booked_at timestamptz, created_at timestamptz not null default now()
);
create table public.payment_records (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 booking_id uuid not null references public.bookings(id) on delete cascade, amount numeric(14,2) not null,
 currency char(3) not null default 'INR', provider text, provider_payment_id text, status text not null default 'pending',
 paid_at timestamptz, created_at timestamptz not null default now()
);
create table public.documents (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 property_id uuid references public.properties(id) on delete cascade, lead_id uuid references public.leads(id) on delete cascade,
 booking_id uuid references public.bookings(id) on delete cascade, name text not null, document_type text,
 storage_path text not null, uploaded_by uuid references public.profiles(id) on delete set null, created_at timestamptz not null default now()
);
create table public.automation_rules (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 name text not null, trigger_event text not null, conditions jsonb not null default '{}'::jsonb,
 actions jsonb not null default '[]'::jsonb, is_enabled boolean not null default false,
 created_at timestamptz not null default now()
);
create table public.automation_runs (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 rule_id uuid references public.automation_rules(id) on delete set null, status text not null default 'queued',
 input_payload jsonb not null default '{}'::jsonb, result_payload jsonb not null default '{}'::jsonb,
 error_message text, started_at timestamptz, completed_at timestamptz, created_at timestamptz not null default now()
);
create table public.integrations (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null references public.organizations(id) on delete cascade,
 provider text not null, status text not null default 'disconnected', external_account_id text,
 settings jsonb not null default '{}'::jsonb, connected_at timestamptz, created_at timestamptz not null default now(),
 unique(organization_id,provider)
);
create table public.subscriptions (
 id uuid primary key default gen_random_uuid(), organization_id uuid not null unique references public.organizations(id) on delete cascade,
 plan_code text not null default 'starter', status text not null default 'trial', provider text not null default 'razorpay',
 provider_customer_id text, provider_subscription_id text, current_period_start timestamptz, current_period_end timestamptz,
 created_at timestamptz not null default now()
);
create table public.audit_logs (
 id bigint generated always as identity primary key, organization_id uuid not null references public.organizations(id) on delete cascade,
 actor_id uuid references public.profiles(id) on delete set null, action text not null, entity_type text not null,
 entity_id text, metadata jsonb not null default '{}'::jsonb, created_at timestamptz not null default now()
);

create or replace function public.is_org_member(target_org uuid)
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.memberships m where m.organization_id=target_org and m.user_id=auth.uid() and m.is_active); $$;
create or replace function public.has_org_role(target_org uuid, allowed_roles public.member_role[])
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.memberships m where m.organization_id=target_org and m.user_id=auth.uid() and m.is_active and m.role=any(allowed_roles)); $$;

alter table public.organizations enable row level security;
alter table public.profiles enable row level security;
alter table public.memberships enable row level security;
do $$
declare t text;
begin
 foreach t in array array['projects','properties','property_media','leads','lead_activities','site_visits','bookings','payment_records','documents','automation_rules','automation_runs','integrations','subscriptions','audit_logs'] loop
  execute format('alter table public.%I enable row level security',t);
  execute format('create policy %I on public.%I for select using (public.is_org_member(organization_id))',t||'_select_member',t);
  execute format('create policy %I on public.%I for insert with check (public.has_org_role(organization_id,array[''owner'',''admin'',''manager'',''agent'']::public.member_role[]))',t||'_insert_team',t);
  execute format('create policy %I on public.%I for update using (public.has_org_role(organization_id,array[''owner'',''admin'',''manager'',''agent'']::public.member_role[])) with check (public.is_org_member(organization_id))',t||'_update_team',t);
  execute format('create policy %I on public.%I for delete using (public.has_org_role(organization_id,array[''owner'',''admin'',''manager'']::public.member_role[]))',t||'_delete_manager',t);
 end loop;
end $$;
create policy organizations_select_member on public.organizations for select using(public.is_org_member(id));
create policy organizations_update_admin on public.organizations for update using(public.has_org_role(id,array['owner','admin']::public.member_role[])) with check(public.has_org_role(id,array['owner','admin']::public.member_role[]));
create policy profiles_select_self on public.profiles for select using(id=auth.uid());
create policy profiles_update_self on public.profiles for update using(id=auth.uid()) with check(id=auth.uid());
create policy memberships_select_org on public.memberships for select using(public.is_org_member(organization_id));
create policy memberships_manage_admin on public.memberships for all using(public.has_org_role(organization_id,array['owner','admin']::public.member_role[])) with check(public.has_org_role(organization_id,array['owner','admin']::public.member_role[]));

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=public
as $$ begin insert into public.profiles(id,full_name) values(new.id,coalesce(new.raw_user_meta_data->>'full_name',new.email)) on conflict(id) do nothing; return new; end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Production hardening still required: secure tenant onboarding/invitations, granular finance roles,
-- private Storage bucket policies, immutable audit logs, and end-to-end tenant isolation tests.
