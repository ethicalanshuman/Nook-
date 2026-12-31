# NOOK — Master Product Specification

**Product vision:** Every space. One place.  
**Product direction:** A connected property-management and property-discovery ecosystem.  
**Repository:** ethicalanshuman/Nook-  
**Document status:** Product scope approved; implementation status must be verified separately.  
**Strategy:** Plan product workstreams in parallel; build and release in dependency-aware phases.

---

## 1. Product vision and product family

NOOK is one connected platform with three user-facing product areas and one internal company administration area:

1. **NOOK Manage** — property owners, managers, staff and tenants manage rental properties and day-to-day operations.
2. **NOOK Discover** — property owners publish available spaces and property seekers search, enquire and request visits.
3. **NOOK Services** — customers discover and book verified property-related service providers.
4. **NOOK Admin** — authorized NOOK company staff manage platform operations, subscriptions, users, listings, providers, support and platform-level reporting.

These are connected modules of one NOOK platform, not three unrelated apps. Shared identity, permissions, notifications, support, documents and audit foundations should be reused where appropriate.

## 2. Product principles

- Mobile-first experience for Android and iPad; preserve responsive behavior and plan for future web/admin tooling.
- Preserve the approved NOOK identity: original orange interlocking/infinity-style double-O wordmark, warm cream background (#FFF8EF), orange (#F07832), dark (#292521), and tagline “Every space. One place.” Do not substitute a generic wordmark or add a roof/house icon.
- Preserve the existing approved Owner/Tenant flows and dashboard baseline unless a reviewed change is necessary.
- No duplicate workflows: one authoritative record and workflow for each business concept.
- Real functionality must be distinguished from mock/demo/local-only behavior.
- Never claim a feature is production-ready until backend, permissions, error handling, persistence and relevant tests are verified.
- Protect tenant and owner data through strict tenant/property-level authorization.
- Build in phases; parallelize design and independent workstreams, not unsafe releases.

## 3. User types and permissions

### External platform users
- **Owner:** owns/manages properties; controls property settings, team invitations, financial records and tenant relationships.
- **Manager:** manages only properties and actions assigned by an owner.
- **Accountant:** permitted finance, bills, payments, receipts and relevant reports; no unrelated account/security controls.
- **Staff:** limited assigned operational tasks such as maintenance, inspections and inventory.
- **Tenant:** accesses only their own tenancy, bills, payments, receipts, documents, requests, notices and relevant property information.
- **Property seeker:** searches public/approved listings and submits enquiries or visit requests.
- **Service provider:** maintains a provider profile, service categories, availability, quotes and bookings.

### Internal NOOK users
- **Platform Admin:** authorized NOOK staff with platform-level access to users, subscriptions, listings, providers, support and operational controls.
- **Support Agent / Operations Staff:** scoped internal permissions; sensitive actions should be restricted and audited.

Role permissions must be explicit and configurable by the Owner where safe. A manager or staff member must never gain access to another owner's property by guessing an ID or URL. Platform-admin access must be separately authenticated and audited.

## 4. Master feature inventory

### A. NOOK Manage — property and tenant management
1. Add Property and Property Profiles
2. Multiple Properties
3. Rooms / Flats / Beds and occupancy states
4. Tenant List and Tenant Profiles
5. New Tenant / Joining Code / Joining Requests
6. Multiple Owner and Manager Access
7. Tenant History (past tenancies and historical records)
8. Tenant Exit Management
9. Vacancy and Room Availability
10. Property Inspection
11. Rental Agreement Management
12. Document Vault
13. Inventory Register
14. Calendar and Events

### B. NOOK Manage — finance and billing
1. Make Bill
2. Auto-Created / Pending Bills
3. Manual Bills
4. Rent and Electricity Billing
5. Meter Readings and Meter History
6. Recent Payments
7. Payment Review / Approval
8. Pending Rent
9. Advance Payment
10. Security Deposit Management
11. Digital Receipts
12. Expense and Profit Tracking
13. Reports and Analytics
14. Subscription and Plan Management for NOOK customers

### C. NOOK Manage — operations and communication
1. Tenant Complaints (tenant-to-property-owner)
2. Maintenance Management and work orders
3. Announcements
4. Notification Centre
5. Automatic Rent Reminders
6. Help and Support Centre (user-to-NOOK company)
7. Service Request Tracking
8. Activity Log
9. Account Security

### D. NOOK Discover — property discovery
1. Owner listing creation and management
2. Available room / flat / hostel listings
3. Search by location, property type, availability and budget
4. Filters and sorting
5. Listing photos, facilities, rules and descriptions
6. Enquiry submission and enquiry inbox
7. Visit requests and scheduling
8. Lead Management CRM and follow-ups
9. Listing moderation and reporting
10. Featured / promoted listings (future monetization)

### E. NOOK Services — provider marketplace
1. Service provider registration and profiles
2. Provider verification and approval
3. Categories: electrician, plumber, cleaner, painter, repair and other approved property services
4. Service area and availability
5. Service request and booking
6. Quote / estimate workflow
7. Booking status and tracking
8. Ratings and reviews
9. Provider support and dispute handling
10. Provider subscription or commission model

### F. NOOK Admin — company operations
1. Platform overview and KPIs
2. User and role administration
3. Property and listing moderation
4. Provider verification and management
5. Subscription plans and billing operations
6. Support ticket queue and escalation
7. Booking and marketplace oversight
8. Platform revenue and operational reports
9. Audit trail for privileged actions
10. Platform configuration and feature controls

### G. Cross-platform capabilities
1. Language Settings (initially Hindi and English; architecture localization-ready)
2. Regional Settings (timezone, date, number and currency formats)
3. Multi-Currency readiness for expansion
4. Notification preferences and delivery history
5. Account security, sessions and device management
6. Privacy, consent and data export/deletion workflows where legally required

## 5. Workflow boundaries — prevent duplication

- **Complaints vs Help & Support:** Complaints are tenant-to-landlord/property issues. Help & Support is owner/tenant/provider-to-NOOK company support.
- **Complaints vs Maintenance:** A property complaint may create or link to a maintenance work order. Keep one issue record and show relevant views; do not create duplicate requests.
- **Make Bill vs Meter History:** Meter History stores timestamped readings. Make Bill consumes the applicable reading and tariff to calculate a bill. Reading history is not a second billing system.
- **Tenant List vs Tenant History:** Tenant List shows current active tenancies. Tenant History stores previous and current tenancy history without duplicating tenant identity.
- **Tenant Exit vs Security Deposit:** Exit workflow calculates final dues, deductions and refundable balance. Deposit ledger remains the source of truth.
- **Recent Payments vs Digital Receipts:** Payment records are authoritative transactions. A receipt is a generated document referencing a confirmed payment; never create a second payment record.
- **Notification Centre vs Announcements:** Notifications are system/user alerts. Announcements are authored messages from an owner/property manager.
- **Notification Centre vs Activity Log:** Notifications tell a user something needs attention. Activity Log is an audit record of who did what and when.
- **Calendar vs Reminders:** Calendar displays events and due dates. Reminder rules schedule notifications; do not duplicate event records.
- **Tenant Self-Service vs Tenant Profile:** Tenant Self-Service is the tenant-facing presentation/actions over the same tenant, bill, payment and document records.
- **Marketplace vs Maintenance:** Maintenance is the property owner's internal work-order process. NOOK Services is an external provider discovery/booking marketplace; a work order may optionally be fulfilled by a marketplace provider.
- **Document Vault vs Agreements/Receipts:** Vault stores and organizes files. Agreements and receipts remain typed business records linked to their stored documents.

## 6. Key end-to-end workflows

### Tenant onboarding
Owner creates/invites tenant → tenant receives secure joining code/invitation → tenant submits required details → owner approves → active tenancy and room occupancy are created → tenant gets access only to their own tenancy.

### Billing and payment
Billing cycle or owner action creates a bill → bill references rent, applicable meter reading and tariff → tenant views bill → tenant submits payment proof or uses an enabled payment provider → owner/system verifies payment → payment ledger updates → digital receipt is generated → relevant notifications are sent.

### Security deposit
Deposit is recorded separately from rent income → deposit transactions and adjustments are auditable → exit workflow calculates eligible deductions and refundable balance → owner confirms settlement → tenant receives settlement statement/receipt.

### Tenant exit
Tenant/owner starts exit workflow → move-out date and final meter reading captured → pending bills and rent calculated → damage/maintenance deductions documented → deposit settlement calculated → final statement reviewed → owner confirms → tenancy closes and room becomes vacant. Preserve historical records.

### Maintenance
Tenant or owner reports issue → complaint/issue is triaged → work order assigned to staff or provider → status moves through Pending, Assigned, In Progress and Completed (with Cancelled where appropriate) → costs, evidence and notes are recorded → requester is notified.

### Discover enquiry
Owner publishes an available listing → seeker searches and views details → seeker submits enquiry → owner receives lead → follow-up and visit are recorded → listing availability is updated when the property is no longer available.

### Services booking
Customer selects verified provider/service → submits service request → provider responds with availability/quote → customer confirms → booking is tracked through completion → rating/review and dispute path are available.

### Support
User creates support ticket with category, description and optional attachments → unique ticket ID issued → NOOK support agent handles ticket → status is Open, In Progress, Waiting for User or Resolved → user receives updates and can rate support.

## 7. Data architecture principles

Use a relational, normalized data model with stable IDs and explicit ownership. Exact database technology and schema must be selected after inspecting the current repository/backend.

Core entities expected:
- users, user_profiles, sessions, devices
- roles, permissions, user_property_memberships, invitations
- properties, buildings, units, rooms, beds, occupancy
- tenants, tenancy_records, joining_requests, exit_records
- rental_agreements, documents, document_links
- bills, bill_line_items, meter_readings, tariffs
- payments, payment_verifications, receipts
- deposits, deposit_transactions, deposit_settlements
- expenses, maintenance_issues, work_orders, inspections
- inventory_items, inventory_assignments
- announcements, notifications, notification_preferences, reminder_rules
- calendar_events
- support_tickets, support_messages, support_attachments
- listings, listing_photos, enquiries, visits, leads, lead_activities
- service_providers, provider_services, service_requests, quotes, bookings, reviews
- subscription_plans, subscriptions, invoices
- audit_events, platform_settings

Data rules:
- Every property-owned record must carry a validated property/owner scope where applicable.
- Every tenant-visible record must be authorized against the authenticated tenant's active or historical tenancy.
- Financial records must use immutable transaction references and auditable adjustments; avoid silently overwriting confirmed transactions.
- Store money using integer minor units (e.g. paise) or an exact decimal type, never floating-point arithmetic.
- Store timestamps consistently (UTC) and render in the user's configured timezone.
- Documents must use private storage and short-lived authorized access links; do not expose public object paths.
- Apply database constraints, indexes, retention policies and backups.
- Keep sensitive identity documents and financial data out of logs and analytics events.

## 8. Security, privacy and reliability requirements

- Secure authentication and recovery; OTP/payment provider integration only when properly configured.
- Server-side authorization on every protected read/write; client-side hiding is not security.
- Strict owner/property/tenant isolation and negative authorization tests.
- Role-based access control and least privilege.
- Session/device visibility, revoke session and logout-all controls.
- Audit sensitive actions: approvals, bill changes, payment verification, deposit settlement, role changes, document access and admin actions.
- Encrypt transport and sensitive stored data; protect secrets outside source control.
- Rate-limit authentication, enquiry, support and payment-related endpoints.
- Validate uploads, file types and size; scan files where infrastructure supports it.
- Backup/restore tests, monitoring, error reporting and incident response process.
- Publish privacy policy, terms, support contacts and relevant consent flows before public launch.
- Marketplace provider verification, user reporting, dispute handling and moderation controls.

## 9. Integrations — staged, not assumed

Potential integrations requiring provider selection, credentials, legal review and testing:
- SMS/OTP provider
- Payment gateway
- Push notifications
- Email delivery
- WhatsApp Business API (only through approved official integration)
- Maps/geocoding and location search
- Private file/document storage
- Analytics and crash monitoring

Until configured and tested, mark these as planned/not connected. Do not imply WhatsApp, payment, OTP, maps or automated messaging is live.

## 10. Monetization

Potential revenue streams:
- NOOK Manage owner subscriptions (pilot pricing to be validated)
- Annual subscriptions and larger portfolio/hostel plans
- Featured Discover listings and promotion
- NOOK Services provider subscriptions or completed-booking commission
- Optional premium reports/analytics

Pricing, taxes, gateway fees, refunds, commissions and invoicing require validation before launch. Do not hard-code an unverified commercial model into product logic.

## 11. Roadmap and dependencies

### Foundation track (must precede production financial features)
- Repository and architecture audit
- Backend/database decision and environments
- Authentication, roles, permissions and property scoping
- Audit logging, storage and backups
- API conventions, error handling and automated tests

### Manage track
1. Stabilize current property, tenant and dashboard flows.
2. Implement persistent property/room/tenant records and secure joining.
3. Complete bill, meter, payment verification and receipt ledger.
4. Add deposits, advance, exit and settlement.
5. Add maintenance, inventory, inspections and calendar.
6. Add notification rules, support and document vault.
7. Add reports, language and regional settings.

### Discover track (design and prototype can run in parallel)
1. Listing data model and owner listing management.
2. Search, filters, location and listing detail.
3. Enquiry inbox, lead CRM and visits.
4. Moderation, reporting and featured listing controls.
5. Closed pilot after privacy and listing verification.

### Services track (design and provider research can run in parallel)
1. Provider categories, registration and verification policy.
2. Provider profiles, service areas and availability.
3. Requests, quotes and bookings.
4. Reviews, disputes and moderation.
5. Commission/subscription billing after transaction and refund rules are defined.

### Admin and analytics track
1. Internal admin authentication and permission separation.
2. User, listing, provider and support operations.
3. Subscription and finance operations.
4. Platform analytics and audit reports.

### Release gates
- **Internal Alpha:** core owner/tenant workflows with test data.
- **Closed Beta:** selected real owners and tenants; support and recovery processes operational.
- **Public V1:** stable NOOK Manage, security and financial reconciliation verified.
- **V1.x:** Discover listings and enquiry workflows.
- **V2:** Services marketplace after provider verification and dispute operations are ready.
- **V3:** advanced insights, localization and regional expansion.

Parallel work is permitted for discovery, UX, data contracts and independent modules. Shared backend contracts and security foundations must be agreed before dependent implementation is merged.

## 12. Acceptance criteria — definition of done

A feature is not complete just because its screen exists. Each feature must have:
1. Approved user flow and permissions.
2. Persistent backend data where required.
3. Server-side authorization and validation.
4. Loading, empty, success and error states.
5. Accessibility and responsive behavior for supported devices.
6. Unit/widget tests and relevant integration tests.
7. Negative tests for unauthorized access and cross-owner data leakage.
8. Audit/notification behavior where required.
9. Documentation and migration/backward-compatibility review.
10. Tested build and verified deployment status before being called released.

## 13. Current implementation status — must be audited

Previously discussed repository state includes Flutter/Dart screens and some dashboard/admin work. Some existing workflows were described as demo or in-memory/local state, and backend authentication, permissions, live bookings and payment integrations were not established as complete in the prior project review.

Therefore:
- This document records the approved target scope; it does not assert that all features exist in code.
- Before coding, inspect the current default branch, commits, screens, data sources, tests and deployment pipeline.
- Classify every feature as **Existing & Verified**, **Partially Implemented**, **Demo/Local Only**, **Not Started** or **Blocked by Integration**.
- Preserve working baseline and branding; implement changes incrementally with tests.
- Do not claim build/test/deployment success without actual tool output.

## 14. Immediate next execution steps

1. Audit the current repository and establish the exact baseline commit.
2. Create a feature-status matrix against this specification.
3. Inspect current backend/data persistence and identify missing foundations.
4. Propose the target architecture and migration plan before changing production workflows.
5. Implement the first secure foundation milestone on a separate development branch.
6. Test and review before merging.

---

**Product scope decision:** NOOK is approved as one connected ecosystem covering Manage, Discover, Services and internal Admin.  
**Development strategy:** parallel planning and independent workstreams, phased implementation and gated releases.  
**Source of truth:** this document is the master product scope; implementation status remains determined by repository inspection and verified tests.


## 15. Competitor research — additional approved feature candidates

A comparative review of publicly described capabilities from ADDA, NoBrokerHood, MyGate and rental-management platforms identified the following gaps or features that were not explicitly specified in the earlier NOOK scope. These are selected for NOOK's rental-building, flat and hostel audience; gated-community-only capabilities remain optional extensions.

### Add to the product scope

1. **Partial Payments & Payment Plans**
   - Allow owners to enable or disable part-payment per property or bill.
   - Track amount paid, balance due, due date and allocation to bill line items.
   - Define rules for advance allocation and prevent double counting.
   - Do not treat a submitted payment proof as confirmed money until verified.

2. **Late Fee & Grace-Period Rules**
   - Configurable grace period, flat fee or percentage-based late charge, cap and waiver workflow.
   - Rules must be visible to tenant before billing and must follow applicable law/contract.
   - Every charge, waiver and override is auditable.

3. **Bank Reconciliation & Payment Matching**
   - Import bank statements/transaction files where supported and match entries to payment records.
   - Flag unmatched, duplicate, reversed and partial transactions for human review.
   - Do not initiate bank access or payments without a vetted provider and explicit consent.
   - Integrate with existing Payments and Reports; do not create a second ledger.

4. **Owner Statements & Scheduled Portfolio Reports**
   - Generate monthly owner/property statements with rent due/received, expenses, deposit liabilities, occupancy, vacancy duration and net operating result.
   - Support scheduled delivery to authorized owners/managers.
   - Reuse Reports & Analytics and existing financial records.

5. **Tenant Application & Screening Workflow**
   - Enquiry → application → owner review → document/consent collection → decision → tenancy onboarding.
   - Optional reference checks or third-party verification only with informed consent and lawful provider integrations.
   - No opaque automated rejection or discriminatory scoring; owner makes the decision.

6. **Digital Agreement Signing**
   - Agreement templates, version history, signer identity/consent, signature status and signed-copy storage.
   - Use a legally appropriate e-sign provider and validate local legal requirements before claiming legal validity.
   - Integrate with Rental Agreement Management and Document Vault.

7. **Listing Distribution / Syndication**
   - Prepare one listing for NOOK Discover and, where partner APIs/agreements permit, selected external listing channels.
   - Track channel status, last sync, enquiry source and duplicate leads.
   - External distribution is integration-dependent; do not promise unsupported portals.

8. **Visitor & Delivery Management (optional property mode)**
   - Tenant-issued visitor invitations, one-time/recurring entry codes, visitor check-in/out and delivery/parcel logs.
   - Optional guard/front-desk role with masked tenant contact details and limited access.
   - Enable only for properties that actually have a gate/front desk; do not force this into every independent flat.

9. **Parking & Key Register**
   - Assign parking slots and record vehicle details where relevant.
   - Track physical keys/access cards issued, returned, lost or replaced.
   - Restrict sensitive access information to authorized owner/manager/security roles.

10. **Staff Attendance & Shift Roster**
    - Optional attendance and shift logs for guards, cleaners and property staff.
    - Manual/QR attendance initially; biometric or device integrations only after privacy, consent and vendor review.
    - Keep staff attendance separate from tenant attendance.

11. **Vendor Contracts & Preventive Maintenance (AMC)**
    - Vendor directory, contract/AMC dates, warranties, service-level commitments and visit history.
    - Reminders for contract/warranty expiry and scheduled preventive maintenance.
    - Connect vendors to Maintenance, Inventory and NOOK Services without duplicating provider profiles.

12. **Purchase Requests & Purchase Orders**
    - Staff raises purchase request → authorized manager approves by budget/threshold → purchase order issued → goods/services received → invoice/expense recorded.
    - Role-based approval limits, attachment support and audit history.
    - Connect to Expense Tracking and Inventory; no separate accounting ledger.

13. **Amenity / Shared Facility Booking**
    - Optional bookable resources such as common room, rooftop, laundry, guest room or parking.
    - Availability slots, capacity, booking rules, fees/deposits, cancellation and refund status.
    - Integrate with Calendar, Billing and Notifications; only show when owner enables facilities.

14. **Polls, Surveys & Resident Feedback**
    - Owners/managers can publish non-binding polls or surveys for a property.
    - Anonymous mode only where suitable; eligibility and one-response rules must be clear.
    - Formal legal/association elections are out of scope until identity, governance and legal controls are designed.

15. **Accounting Export & Audit Pack**
    - Export categorized income/expense/payment records and supporting receipts/documents to CSV/PDF and compatible accounting formats where feasible.
    - Include date range, property scope, opening/closing balances and reconciliation exceptions.
    - Exports must respect role permissions and be logged.

### Optional later extensions — not core launch requirements

- Guard/front-desk companion app or limited staff mode.
- Gate hardware, QR/RFID, boom barriers, biometric devices and IoT sensors.
- Prepaid smart-meter integrations.
- Tally/other accounting integrations.
- Advanced statutory accounting, GST/TDS and tax workflows after professional review.
- Community classifieds and resident-to-resident marketplace (distinct from NOOK Services provider marketplace).

### Prioritization

**P1 — strong rental-business value**
- Partial payments and payment plans
- Grace-period and late-fee rules
- Owner statements and scheduled reports
- Digital agreement signing
- Tenant application workflow
- Accounting exports

**P2 — scale and operational efficiency**
- Bank reconciliation
- Vendor contracts and preventive maintenance
- Purchase requests/orders
- Listing distribution
- Parking and key register
- Amenity booking (where relevant)

**P3 — property-type dependent / later**
- Visitor and delivery management
- Staff attendance and shifts
- Polls and surveys
- Guard companion app, gate hardware and IoT integrations
- Prepaid meter and accounting-system integrations

### Competitor research sources

- ADDA Rental Management: https://ind.adda.io/rental-management
- ADDA Apartment Management: https://ind.adda.io/apartment-management-system
- NoBrokerHood feature overview: https://www.nobrokerhood.com/solutions/nobrokerhood-features
- MyGate Google Play listing: https://play.google.com/store/apps/details?id=com.mygate.user
- Zoho Creator rental-management software comparison: https://www.zoho.com/creator/decode/best-rental-management-software

Competitor pages describe their own products and claims; they are used as feature-discovery references, not as independent verification of quality or performance.


## 16. Extended ecosystem research — additional non-duplicate capabilities

A second research pass reviewed rental/property-management software, Indian property portals, resident platforms, payment infrastructure, provider marketplaces, tenant lifecycle workflows and privacy/trust requirements. This section adds capabilities only where the existing inventory did not already define the same workflow. Where an existing module owns the underlying record, these are extensions of that module—not parallel systems.

### A. NOOK Manage — tenancy lifecycle and property operations

16. **Move-in Condition & Handover Evidence Pack**
    - At handover, capture room-by-room timestamped photos, meter readings, fixture condition, keys/access cards and jointly acknowledged notes.
    - Generate a dated handover report visible to authorized owner and tenant.
    - At move-out, compare against the same baseline and show proposed damage claims separately from normal wear and tear.
    - Extends Property Inspection, Inventory Register and Tenant Exit; it must not create a second inspection or deposit ledger.

17. **Rent Revision & Lease Change Workflow**
    - Prepare proposed rent changes, effective date, notice period, reason and supporting agreement clause.
    - Tenant can view, acknowledge, discuss or raise a dispute; owner confirms the final amendment.
    - Preserve old and new terms, consent, timestamps and signed amendment documents.
    - Connect to Rental Agreement Management, Digital Agreement Signing and billing schedules; never silently rewrite historical bills.

18. **Owner Offer Guardrails & Counter-Offer History**
    - Owner can set confidential negotiation boundaries for a listing: minimum acceptable rent, deposit range, preferred tenure and permitted move-in date.
    - An offer outside those boundaries requires explicit owner approval; owner may accept, decline or counter.
    - Keep a versioned offer history and disclose only the terms intended for each participant.
    - This is a Discover-to-Lease negotiation workflow, not another CRM or tenant-screening score.

19. **Multi-Utility Billing & Tariff Rules**
    - Support configurable bill components beyond electricity: water, gas, internet, common-area charges and other owner-defined utilities.
    - Each component can use fixed, measured, percentage/shared allocation or manually entered charges, with effective-dated tariffs and visible calculation details.
    - Preserve source readings and bill-line provenance; avoid double charging when a utility is already included in rent.
    - Extends Make Bill and Meter History; one bill and one financial ledger remain authoritative.

20. **Shared Utility Allocation & Sub-meter Reconciliation**
    - Allocate a master utility bill across units using approved methods such as sub-meter consumption, occupancy, area, equal share or owner-defined weights.
    - Show the total source invoice, allocation method, unit shares and any unallocated difference.
    - Flag missing/implausible readings for review; never silently distribute unexplained differences.
    - This is a specialized calculation within utility billing, not a separate accounting system.

21. **Vacancy Waitlist & Matching Queue**
    - Let seekers opt into a waitlist for a property, room type, locality, budget and availability window.
    - Notify eligible seekers when a matching vacancy becomes available, subject to listing visibility and contact preferences.
    - Owners can review the queue and invite applications; waitlist membership is not a booking or promise of allotment.
    - Connects Discover search, saved preferences, enquiry and application workflow.

22. **Portfolio Bulk Operations**
    - Authorized owners/managers can perform controlled bulk actions across selected properties/units, such as update availability, assign staff, publish notices, export records or apply a reviewed reminder rule.
    - Preview affected records, validate permissions and show a confirmation summary before execution.
    - High-impact financial, agreement, access and deletion actions remain individually confirmed or excluded from bulk actions.
    - Reduces repetitive administration without creating a second property-management workflow.

23. **Tenant Move-in Orientation & House-rule Acknowledgement**
    - Present property-specific rules, emergency contacts, utility instructions, waste/parking guidance and move-in steps during onboarding.
    - Record the exact version shown, acknowledgement timestamp and any required tenant response.
    - Owners can update future versions without overwriting prior acknowledgements.
    - Reuses Announcements, Document Vault and Tenant Onboarding; it is a structured acknowledgement flow, not another chat or announcement feed.

### B. NOOK Discover — trust, search and conversion

24. **Listing Freshness & Availability Confidence**
    - Require periodic owner/agent confirmation that a listing is still available and its rent, deposit, photos and key facts remain accurate.
    - Automatically reduce visibility or pause stale listings until reconfirmed; show last-confirmed date.
    - Allow seekers to report already-rented, unavailable or inaccurate listings.
    - Complements existing Listing Moderation; availability is never inferred solely from an old listing.

25. **Owner / Agent Identity & Listing Authority Verification**
    - Separate phone/account verification from proof that a person is authorized to advertise a specific property.
    - Support owner, authorized representative and broker roles with evidence review and expiry/revalidation.
    - Display precise verification labels (for example, “phone verified” or “authority documents reviewed”), not an ambiguous blanket “100% verified” badge.
    - Restrict document access and retain reviewer/audit history.

26. **Duplicate, Impersonation & Scam Case Detection**
    - Detect likely duplicate listings, reused photos/contact details, suspicious price deviations, impersonation and repeated abuse patterns.
    - Provide report categories, evidence upload, case status, human review, appeal and enforcement history.
    - Avoid automatic public accusations; use risk flags for moderation review.
    - Builds on Listing Moderation and Admin audit tools; reports feed one Trust & Safety case queue.

27. **Brokerage & Total Move-in Cost Disclosure**
    - Require clear disclosure of brokerage, service fees, refundable/non-refundable charges, deposit, advance rent and other mandatory costs before a seeker submits an enquiry or application.
    - Show an estimated move-in amount with itemized assumptions and distinguish owner-posted from broker-posted listings.
    - Track changes to disclosed fees and require re-acknowledgement for material changes.
    - Complements listing details and tenant application; does not create another payment ledger.

28. **Saved Searches, Price/Availability Alerts & Search Preferences**
    - Seekers can save search criteria and receive opt-in alerts for new matches, material rent changes or availability changes.
    - Provide frequency controls, quiet hours, channel preferences and one-tap pause/unsubscribe.
    - Reuse Discover search and Notification Preferences; do not create a separate messaging system.

29. **Map-Based Area & Commute Discovery**
    - Add map-based search with location clusters, drawn search areas and optional nearby landmarks/transit/commute estimates where reliable data is available.
    - Clearly label estimated travel times and third-party map data; allow list-only search for users who do not want location access.
    - Keep precise seeker location private and request permission only when needed.
    - Extends Discover filters; external maps/places/route data require provider selection and licensing.

30. **Lead Assignment, Response SLA & Source Attribution**
    - Route enquiries to the responsible owner, manager or broker based on property assignment and availability.
    - Track first-response time, follow-up due dates, enquiry source, visit conversion and unassigned/overdue leads.
    - Allow reassignment with a reason and preserve the full lead activity history.
    - Extends Lead Management CRM; it does not create a separate lead record.

### C. NOOK Services — service delivery and provider operations

31. **Service Scheduling, Dispatch & Rescheduling**
    - Support appointment windows, provider travel/service-area constraints, assignment, customer confirmation and rescheduling.
    - Notify both sides of schedule changes and retain the agreed appointment history.
    - Handle urgent requests separately from ordinary appointments with clear availability disclaimers.
    - Extends existing booking status/tracking; one booking remains authoritative.

32. **Service Completion Evidence, Warranty & Rework**
    - Provider records work performed, materials/parts, before-and-after evidence and customer completion acknowledgement.
    - Support a defined workmanship warranty window, rework request and escalation linked to the original booking.
    - Separate a genuine service-quality complaint from a new maintenance issue.
    - Extends Reviews, Maintenance and Dispute Handling; do not create a duplicate booking.

33. **Provider Settlement & Commission Reconciliation**
    - Maintain a transparent statement of completed jobs, platform commission, taxes/adjustments where applicable, refunds/chargebacks and provider payable balance.
    - Define settlement eligibility, hold reasons, payout status and downloadable statements.
    - Actual payouts require a regulated/approved payment partner and contractual/legal review; NOOK must not act as an unlicensed wallet or escrow.
    - This is the provider side of the existing marketplace financial model, not a second customer payment ledger.

34. **Booking Cancellation, No-show & Refund Policy Engine**
    - Define customer/provider cancellation windows, late cancellation, no-show evidence, rescheduling limits and refund eligibility before confirmation.
    - Apply the policy consistently, show the calculation and route exceptions to human review.
    - Record refund status against the original payment; never create an unlinked refund transaction.
    - Extends existing booking and dispute workflows.

### D. NOOK Platform — reliability, governance and integrations

35. **Data Import, Migration & Reconciliation Centre**
    - Guided import for properties, units, tenants, opening balances, agreements and expenses from approved CSV/templates.
    - Validate formats, identify duplicates, preview changes and provide row-level error reports before import.
    - Support migration sign-off and reconciliation totals; imported financial opening balances must be clearly distinguished from verified historical transactions.
    - Provide controlled export for portability and account closure, respecting privacy and permissions.

36. **Consent & Communication Permission Ledger**
    - Record what personal data is collected, for which purpose, the notice/version shown, consent or other lawful basis where applicable, timestamp and withdrawal/preferences.
    - Separate essential service/security notices from optional marketing and promotional messages.
    - Keep channel-specific opt-in/opt-out and proof of communication preference changes.
    - Complements Notification Preferences and Privacy Controls; consent records are not generic activity notifications.

37. **Retention, Deletion & Legal-Hold Workflow**
    - Define retention schedules by record category, legal/contractual requirement and business purpose.
    - Provide authorized data access/export/correction/deletion request handling, identity verification, progress tracking and response evidence.
    - Where records must be retained for legal, financial or dispute reasons, restrict access and document the retention basis rather than silently deleting them.
    - Implement with qualified legal/privacy review for applicable jurisdictions; do not promise deletion where a lawful retention duty applies.

38. **Trust & Safety Case Management**
    - One restricted case-management queue for reports involving scams, harassment, fake listings, impersonation, provider misconduct, review manipulation and platform abuse.
    - Include severity, evidence, affected accounts/listings/bookings, reviewer assignment, actions, appeal and resolution timeline.
    - Separate customer support questions from safety incidents; tightly restrict sensitive evidence and privileged staff access.
    - Extends Listing Moderation and Help & Support without merging their user-facing purposes.

39. **Support Grievance Escalation & Service-Level Tracking**
    - Configure category-based response/resolution targets, escalation timers, reopened cases and supervisor review.
    - Show ticket status and expected next update to the user; measure backlog and missed targets internally.
    - Publish the applicable grievance contact/process and escalation path after legal review.
    - Extends Help & Support tickets; no parallel support inbox.

40. **Platform Status & Incident Communication**
    - Publish service availability, planned maintenance, active incidents, affected modules and resolution updates.
    - Provide internal incident ownership, severity, timeline, customer-impact notes and post-incident review.
    - Keep incident notices separate from property announcements and ordinary notifications.
    - Helps users distinguish a NOOK outage from a property-specific issue.

41. **Partner API, Webhooks & Integration Control Centre**
    - Provide documented, versioned APIs/webhooks for approved partners (accounting, payment, messaging, maps, screening and listing channels) when business and security readiness permit.
    - Include scoped API keys, OAuth where appropriate, webhook signatures, delivery retries, idempotency, rate limits, revocation and integration event logs.
    - Give owners an integration status/permission view; never expose tenant data to a partner without an authorized purpose and lawful basis.
    - This is the integration platform foundation, not a promise that any named third-party integration is already available.

42. **Low-Connectivity Mode & Safe Sync**
    - Allow selected read-only or draft workflows to remain usable on unreliable networks, with clear last-synced timestamps.
    - Queue only safe, idempotent drafts/actions; require server validation and conflict review before committing financial, tenancy or permission changes.
    - Never show an offline payment or approval as confirmed.
    - Design for mobile networks and low-end devices; define which data may be cached and securely clear it on logout/revocation.

43. **Accessibility & Assisted Interaction**
    - Support screen readers, scalable text, sufficient contrast, keyboard/trackpad navigation, clear focus states and accessible form errors.
    - Offer optional voice input/read-aloud for supported languages, with explicit microphone permission and a text alternative.
    - Test core flows with accessibility checks and users with varied abilities; do not make voice the only way to complete a task.
    - This is a cross-platform quality requirement, not a separate product module.

### Priority and release guidance for Section 16

**P0 — trust, safety and operational foundations before public scale**
- Listing freshness and availability confidence (24)
- Owner/agent authority verification and precise trust labels (25)
- Scam/impersonation case detection and human moderation (26)
- Consent and communication permission ledger (36)
- Retention/deletion/legal-hold workflow (37)
- Trust & Safety case management (38)
- Data import validation and reconciliation (35)
- Low-connectivity safe-sync rules (42)
- Accessibility baseline (43)

**P1 — high-value rental and marketplace conversion**
- Move-in condition and handover evidence (16)
- Rent revision and lease change workflow (17)
- Multi-utility billing and tariff rules (19)
- Brokerage and total move-in cost disclosure (27)
- Saved searches and opt-in alerts (28)
- Lead assignment, response SLA and source attribution (30)
- Support grievance escalation (39)
- Portfolio bulk operations (22)

**P2 — growth and service quality**
- Shared utility allocation/sub-meter reconciliation (20)
- Owner offer guardrails and counter-offer history (18)
- Vacancy waitlist and matching queue (21)
- Tenant move-in orientation and house-rule acknowledgement (23)
- Map-based area/commute discovery (29)
- Service scheduling and dispatch (31)
- Service completion evidence, warranty and rework (32)
- Provider settlement and commission reconciliation (33)
- Cancellation/no-show/refund policy engine (34)
- Partner API/webhooks/integration centre (41)

**P3 — scale and resilience**
- Platform bulk-operation enhancements beyond safe initial actions (22)
- Platform status and incident communication (40)
- Advanced import/migration tooling for large portfolios (35)
- Expanded low-connectivity draft workflows (42)
- Advanced accessibility and assisted interaction (43)

Priorities are proposed product sequencing, not a promise that every feature belongs in the first public release. Validate demand with pilot owners, tenants, seekers and providers before committing build cost.

### Explicit duplicate-control decisions

The following are not new standalone features because NOOK already has an owning module:
- Digital move-in/move-out inspection evidence → Property Inspection + Tenant Exit + Inventory Register.
- Rent increase and agreement amendment history → Rental Agreement Management + Digital Agreement Signing.
- Additional utility charges → Make Bill + Meter History.
- Waitlist and saved search notifications → Discover Search + Lead CRM + Notification Centre.
- Listing reports and fraud flags → Listing Moderation + Admin; Section 16 adds stronger verification and a unified safety-case process.
- Provider appointment and completion records → NOOK Services Booking; Section 16 adds dispatch, warranty and settlement details.
- User consent/preferences → Privacy Controls + Notification Preferences; Section 16 defines purpose/version evidence.
- Data deletion/export → Cross-platform privacy controls; Section 16 defines operational workflow and retention exceptions.
- Offline mode/accessibility → cross-platform engineering requirements, not duplicate user-facing modules.

### Additional research references

- Software Advice, Property Management Software 2026 buyer conversations and common complaints: https://www.softwareadvice.com/property/rental-property-management-software-comparison/
- Capterra, property-management features and buyer priorities: https://www.capterra.com/real-estate-property-management-software/
- Buildium, rental management workflow overview: https://www.buildium.com/blog/what-is-property-management-software/
- ADDA, rental manager and tenant workflows: https://ind.adda.io/rental-management
- PropZolo, India rental workflows, deposits and owner approvals: https://propzolo.com/solutions/property-managers
- Magicbricks, listing freshness and owner/broker transparency: https://www.magicbricks.com/why-trust-us
- NPCI, MyUPI payment mandates and grievance workflows: https://www.npci.org.in/product/myupi.html
- NPCI UPI AutoPay enhancement circular (7 October 2025): https://www.npci.org.in/uploads/UPI_OC_No_223_FY_2025_26_Enhancement_of_UPI_Autopay_88b38535cb.pdf
- Government of India, Digital Personal Data Protection Rules, 2025: https://www.meity.gov.in/static/uploads/2025/11/53450e6e5dc0bfa85ebd78686cadad39.pdf
- NoBrokerHood, resident and property operations: https://www.nobrokerhood.com/solutions/nobrokerhood-features
- MyGate, resident platform capabilities: https://play.google.com/store/apps/details?id=com.mygate.user

Research caveat: competitor feature pages are product descriptions, not independent proof of service quality. Legal, tax, payment, screening, identity-verification and privacy workflows require India-specific professional review and provider due diligence before launch.


## 17. Scope freeze and execution gate — approved operating decision

**Feature-scope status: FROZEN for the current product cycle.**

The approved product scope in Sections 1–16 is the current NOOK target scope. Do not add further feature ideas, competitor suggestions or new modules during the implementation cycle unless one of these conditions is met:
- a critical legal, privacy, security, safety or reliability gap is discovered;
- pilot evidence demonstrates a material user problem not covered by the existing scope;
- an existing requirement is ambiguous or technically impossible and needs an explicit product decision.

Any proposed exception must first be checked against the complete feature inventory and workflow boundaries to prevent duplication. Record the reason, impact, affected module, priority and approval before changing this document. Nice-to-have ideas go into a separate post-freeze backlog and do not interrupt current delivery.

### Approved execution sequence

1. **Repository and implementation audit**
   - Record the default branch and exact baseline commit.
   - Inspect app structure, assets, navigation, screens, state management, data sources, persistence, authentication, backend, configuration, tests, CI and deployment.
   - Classify each in-scope feature as Existing & Verified, Partially Implemented, Demo/Local Only, Not Started or Blocked by Integration.
   - Identify broken flows, duplicated logic, technical debt, secrets/configuration risks and build blockers.
   - Do not change approved visual identity or remove working user flows during audit.

2. **Final UI/UX audit and design lock**
   - Review every existing Owner and Tenant screen against the approved NOOK brand and mobile-first requirements.
   - Check navigation consistency, information hierarchy, spacing, typography, color/contrast, responsive behavior on Android and iPad, touch targets, forms, loading/empty/error/success states and accessibility.
   - Verify that the approved custom NOOK logo and role assets are used consistently.
   - Review complete end-to-end journeys: onboarding, owner dashboard, property, tenant, bill, payment review, receipts, complaints/maintenance, profile and notifications.
   - Create a screen-by-screen issue list with severity and screenshots/evidence where available.
   - Fix and re-test UI/UX issues before backend-dependent screen expansion. Lock the approved baseline after sign-off; subsequent UI changes must follow the design system.

3. **Backend and data architecture**
   - Select the backend only after the repository and current integration audit; document the decision and trade-offs.
   - Define environments, database schema, migrations, API contracts, authentication, role/property-level authorization, file storage, notifications, audit logs, backups and monitoring.
   - Establish server-side ownership and tenancy boundaries before connecting real customer data.
   - Define authoritative records and exact money handling for bills, payments, deposits, expenses and provider settlements.
   - Keep secrets out of source control and use environment-specific configuration.

4. **Secure foundation implementation**
   - Implement authentication/session lifecycle, role and permission model, owner/property scoping, persistent core records, audit events, private document storage and error handling.
   - Add unit, integration and negative authorization tests before migrating financial workflows.
   - Use a separate development branch and small reviewable commits; preserve a recoverable baseline.

5. **Connect and complete NOOK Manage V1**
   - Replace demo/local-only state with authorized persistent backend records.
   - Complete property, room/unit, tenant onboarding, bills, meter readings, payment verification, receipts, deposits, tenant exit and core maintenance.
   - Add reliable loading, offline/error, retry and empty states.
   - Do not enable live payment/OTP/WhatsApp integrations until providers, credentials, legal requirements and end-to-end tests are complete.

6. **Quality gates and release**
   - Verify Android and iPad builds, navigation and key workflows.
   - Test role boundaries, cross-owner isolation, data migration, financial calculations, duplicate requests, retries and failure recovery.
   - Verify backup/restore, privacy disclosures, support and incident processes before public beta.
   - Mark each feature released only after its acceptance criteria in Section 12 are met.

**Working rule:** no more feature expansion during this cycle. Audit first, final UI/UX second, backend foundation third, then implementation in dependency-aware phases. The feature freeze does not mean product scope is permanently closed; it protects delivery focus until a usable, secure NOOK V1 exists.
