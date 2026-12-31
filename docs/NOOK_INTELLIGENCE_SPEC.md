# NOOK Intelligence — Smart Function Specification

**Status:** Approved product direction; implementation pending repository audit and technical design.  
**Purpose:** A shared intelligence and automation layer across NOOK Manage, Discover, Services and Admin.

## 1. Product definition

NOOK Intelligence is not merely a chatbot. It is a permission-aware decision-support and automation layer that:
- summarizes operational and financial data;
- detects exceptions and upcoming tasks;
- recommends next actions with clear reasons;
- automates only explicitly configured, reversible low-risk tasks;
- asks for human confirmation before financial, legal, access-control or externally visible actions;
- records every automated action in the audit log.

## 2. Main user experiences

### Owner / Manager Smart Dashboard
- Today's priorities: bills to create, rent due/overdue, pending payment approvals, joining requests, open complaints/work orders, upcoming exits and agreement expiries.
- Property health: occupancy, vacancy, collection rate, outstanding dues, maintenance workload and expense trends.
- Smart summaries: what changed, what needs attention, why it matters and suggested next step.
- Filters by property, date range and authorized portfolio.

### Tenant Assistant
- Explain current bill and line items using actual bill data.
- Show payment status and confirmed receipts.
- Explain due dates, agreement dates and submitted requests.
- Create a support or maintenance request after tenant confirmation.
- Never disclose another tenant's records or private owner-only data.

### Discover Intelligence
- Listing completeness suggestions (missing photos, amenities, rent, availability or rules).
- Lead prioritization based on explicit signals such as enquiry recency and requested visit; explain ranking.
- Duplicate, suspicious or policy-violating listing flags for human review.
- No discriminatory tenant or seeker scoring.

### Services Intelligence
- Match service requests to provider categories, service areas and stated availability.
- Show transparent reasons for suggested providers.
- Flag overdue bookings and unresolved disputes.
- Provider ranking must use fair, relevant, explainable signals; allow review/appeal.

### NOOK Admin Intelligence
- Platform health and operational queues.
- Subscription/payment exceptions, support backlog, listing/provider verification queues.
- Aggregated metrics with strict staff permissions and privacy safeguards.

## 3. Smart capabilities

1. Daily Briefing: personalized daily/weekly summary based on authorized records.
2. Due-Date Intelligence: upcoming rent, bills, agreement renewals, inspections and maintenance.
3. Collection Insights: outstanding rent, collection trends and ageing buckets.
4. Occupancy Insights: vacant units, upcoming availability and listing readiness.
5. Maintenance Insights: repeated issues, overdue work orders and property cost patterns.
6. Exit & Deposit Checklist: missing readings, pending dues, unresolved damage records and settlement steps.
7. Document Intelligence: identify document type, extract dates/metadata where safe, flag upcoming expiry; user verifies extracted details.
8. Natural-Language Search: ask questions over records the user is authorized to access.
9. Smart Report Builder: generate date/property-filtered reports with definitions and source records.
10. Workflow Suggestions: recommend creating a bill, sending a reminder, assigning a work order or following up on a lead.
11. Reminder Optimization: configurable timing and channels; respect user preferences, quiet hours and opt-outs.
12. Listing Assistant: improve listing completeness and clarity without inventing property facts.
13. Provider Matching: match service category, area, availability and customer preference.
14. Anomaly Flags: unusual bill changes, duplicate payment references, abnormal expenses or suspicious activity for review, never automatic accusation.
15. Multilingual Assistant: Hindi and English initially; language setting controls interface and assistant response language.

## 4. Automation levels and approval

### Level 0 — Inform
Show summaries, metrics and explanations only.

### Level 1 — Recommend
Suggest an action with reason, evidence, impact and destination screen.

### Level 2 — Prepare
Draft a bill, reminder, listing, report or work-order assignment for review. Do not send or finalize it.

### Level 3 — Execute with confirmation
User explicitly confirms each high-impact action. Examples: send external message, publish listing, approve payment, change deposit settlement, invite/remove team member.

### Level 4 — Limited rules-based automation
Only for user-enabled, low-risk and reversible tasks, within defined limits. Examples: in-app reminders, daily summaries, draft creation, internal task notifications. Must support pause, undo where possible, logs and failure alerts.

Never autonomously:
- move money, issue refunds or approve payments;
- alter rent, bill totals, deposits or financial ledgers;
- sign/terminate agreements or make legal decisions;
- change roles, permissions, account recovery or security settings;
- publish listings or send external communications without configured consent/approval;
- make discriminatory decisions or infer protected traits.

## 5. Intelligence data and trust

- Every answer/action must be scoped to authenticated user, role, property and tenancy permissions on the server.
- Show data period, property scope, calculation definition and source records for material financial/operational insights.
- Distinguish confirmed facts, estimates, forecasts and recommendations.
- Never invent missing readings, rent, expenses, provider availability or legal interpretations.
- If source data is incomplete or stale, say so and request correction.
- Forecasts must show assumptions and uncertainty; no guarantee of future occupancy or income.
- Financial totals must use exact decimal/integer minor units and reconciled ledger data.
- Do not train or expose user data across customers; define retention, consent and provider data-processing terms before AI integrations.
- Sensitive identity documents should not be sent to external AI services without explicit privacy/security review and suitable contractual controls.

## 6. Technical architecture

Build NOOK Intelligence as a modular service layer, not business logic embedded in UI screens:
- Permission-aware API/data access layer.
- Deterministic rules and scheduled jobs for due dates, reminders and status checks.
- Analytics/query layer with documented metric definitions.
- Optional AI orchestration layer for natural-language understanding, summaries and drafting.
- Tool/action registry with strict schemas, authorization, validation and approval gates.
- Notification dispatcher respecting channel availability and preferences.
- Audit/event log for recommendations, approvals, executions and failures.
- Monitoring, rate limits, cost controls, retries and idempotency.

AI must not bypass the normal application APIs, permissions, validations or transaction boundaries.

## 7. Suggested data entities

- intelligence_preferences
- insight_events
- insight_dismissals
- automation_rules
- automation_runs
- automation_approvals
- assistant_conversations (only if conversation storage is approved)
- assistant_messages
- action_proposals
- scheduled_jobs
- notification_delivery_logs
- metric_definitions

Each record must carry user/owner/property scope as applicable, timestamps, status, provenance and audit references. Apply retention and deletion rules.

## 8. Rollout

### Smart V1 — deterministic intelligence
- Owner daily briefing and task queue.
- Due-date alerts and configurable reminders.
- Collection/occupancy/maintenance summaries.
- Tenant bill explanation using verified bill records.
- Suggested actions linking to existing screens.
No generative AI required for these functions.

### Smart V1.5 — assisted workflows
- Draft reports and announcements.
- Listing completeness assistant.
- Support-ticket categorization and response drafts.
- Natural-language search over authorized records.
Human review required before sending/publishing.

### Smart V2 — advanced intelligence
- Forecasts with uncertainty and transparent assumptions.
- Anomaly detection and repeated-maintenance insights.
- Provider matching and lead prioritization with explainability.
- Document metadata extraction with human verification.

### Smart V3 — controlled automation
- User-configured rules and schedules.
- Limited low-risk automated actions.
- Approval queues for high-impact actions.
- Monitoring, audit, pause and rollback controls.

## 9. Definition of done

- Server-side authorization tests for every role and cross-owner boundary.
- Metric correctness tests against known test datasets.
- Explainability: every insight shows why it appeared and source period.
- Human approval for sensitive actions.
- Idempotent jobs and duplicate-send protection.
- User controls to configure, pause and disable automations.
- Failure handling, audit logs and delivery status.
- Privacy/security review for AI and document processing.
- Accessibility, localization and mobile performance tests.

## 10. First implementation milestone

1. Audit repository and existing backend/data persistence.
2. Define authoritative data sources for bills, payments, tenants, properties, meter readings and work orders.
3. Implement deterministic Owner Daily Briefing and task-priority engine.
4. Add tenant-safe bill explanation and reminder preferences.
5. Test authorization, metric accuracy, duplicate jobs and failure paths.
6. Only then add an AI model for natural-language search, summaries and drafting.

**Product rule:** NOOK Intelligence assists and automates within explicit permissions. It never becomes an unaccountable actor with unrestricted access to customer data or money.
