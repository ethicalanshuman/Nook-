# NOOK — Preliminary Repository & UI/UX Audit

**Repository:** ethicalanshuman/Nook-  
**Audit type:** Source-level preliminary audit from the current default branch  
**Status:** Preliminary findings verified from source files; device-level visual review and executable build/test verification are still pending.  
**Scope:** Existing Flutter app baseline only. This document does not claim any feature is production-ready.

## 1. Verified project structure and technology

- Flutter / Dart application.
- Entry point: `lib/main.dart`.
- Owner dashboard: `lib/residential_dashboard.dart`.
- Tenant / role workspace and property flows: `lib/workspace.dart`.
- Internal admin preview: `lib/admin_panel.dart`.
- Shared vector wordmark painter: `lib/nook_wordmark.dart`.
- Package manifest: `pubspec.yaml`.
- Current declared direct dependencies: Flutter SDK, `material_ui`, `file_picker`, `cupertino_icons`; test dependency: `flutter_test`.
- README describes PostgreSQL as technology, but the inspected dependency manifest and app source do not show a PostgreSQL client, backend SDK, API client or database integration. Treat PostgreSQL as a stated intention, not a verified connection.
- GitHub Actions workflow found: `.github/workflows/deploy-pages.yml`, which builds and deploys a Flutter Web preview to GitHub Pages. No Android build/release or test workflow was verified in the inspected workflow file.
- Android Gradle config currently uses `applicationId = com.example.nook` and debug signing for release builds. These are pre-release blockers before Play Store distribution.

## 2. Implementation status — source evidence

| Area | Preliminary status | Evidence / notes |
|---|---|---|
| Role selection | Existing UI | Owner and Tenant role cards in `main.dart`. |
| Owner registration | UI exists; integration unverified | Form and navigation exist; persistence/auth provider not established. |
| Tenant registration | Demo/local only | OTP message explicitly says delivery is not connected; any six-digit numeric input passes demo verification. |
| Joining requests | Demo/local only | `NookJoinRequests.requests` is a static in-memory list in `workspace.dart`. |
| Owner dashboard | UI exists; demo/local data | Property, tenant, request, complaint, payment and announcement collections are in-memory lists in `residential_dashboard.dart`. |
| Make Bill | Demo/local only | Uses local tenant maps and appends a demo payment/bill-like record; no persistent billing backend verified. |
| Tenant experience | Partial UI / placeholders | Explore/search shell exists; bookings, payments and profile sections display future-facing placeholder copy. |
| Admin console | Preview/sample data | Admin screen contains hard-coded sample properties, users and bookings and labels itself preview data. No admin authentication/authorization guard was verified in the inspected route. |
| Wordmark | Shared vector painter | `NookWordmarkPainter` is used in the entry screen and owner dashboard. |
| Backend/database | Not verified / not connected | No backend or database client dependency or API integration found in inspected manifest/source. |
| Automated tests | Limited widget tests | `test/widget_test.dart` covers role selection, registration navigation and sample admin navigation. No authorization, persistence, billing-logic or integration tests were verified. |
| CI/CD | Web preview only verified | Existing workflow deploys Flutter Web preview; mobile build/test automation not verified. |

## 3. Preliminary UI/UX findings — resolve before backend screen expansion

### P0 — identity and trust
1. **Brand token mismatch:** master spec defines orange `#F07832`, cream `#FFF8EF`, dark `#292521`; inspected app files use orange `#FF6B00`, cream `#FFF8F1`, dark `#171514`. Confirm final approved brand tokens and centralize them before polishing screens.
2. **Role selection and dashboard wordmark consistency:** same vector painter is reused, which is positive; verify rendered scale, clear space and baseline on real Android and iPad sizes.
3. **Demo-vs-live clarity:** demo OTP, demo bill, pending backend UID and sample admin data must remain clearly labelled until actual backend integration; remove misleading production-like states at release.

### P1 — flow and usability
4. **Tenant flow mismatch:** Tenant landing screen currently emphasizes Explore/listings while registration is a building-code joining flow. Final product decision must clarify separate paths for “Find a place” and “Already have a place / Join with code” without confusing current tenants.
5. **Navigation completeness:** owner currently has Home/Profile bottom navigation; many functions open separate feature pages. Review discoverability and back-navigation across all owner workflows.
6. **Notifications entry:** owner dashboard opens a page titled Notifications, but notification persistence/delivery and full notification-centre behavior are not verified.
7. **Responsive layout:** owner dashboard uses fixed two-column grids and compact action rows. Test narrow Android screens, larger phones, landscape and iPad; adjust breakpoints and max content widths.
8. **Form quality:** verify field validation, keyboard types, input formatting, focus order, error summaries and success confirmation across owner/tenant forms.
9. **Accessibility:** verify text scaling, screen reader labels, contrast, focus indicators and touch-target sizes.
10. **Empty/loading/error states:** several lists begin empty; ensure every screen explains next action and backend loading/failure states are designed before integration.

### P2 — visual system and polish
11. Centralize colors, typography, radii, spacing, icon sizing and button variants into a reusable theme/design-token layer.
12. Check consistency of app bars, cards, chips, dialogs, list rows, bottom navigation and confirmation patterns.
13. Validate logo and role illustrations from bundled assets on actual devices; source-level asset declarations alone do not verify rendered appearance.
14. Remove unused/dead widgets and duplicated style constants after UI regression checks.

## 4. Backend and release blockers — do not bypass

- Select and configure the backend/database after documenting the data model and security model.
- Real authentication, OTP delivery, session lifecycle and account recovery are not verified.
- Server-side role and owner/property/tenant authorization is not verified.
- Persistence for properties, tenants, bills, payments, deposits, expenses and support is not verified.
- Private file storage, secure upload, access control and audit logs are not verified.
- Payment gateway, push, email, WhatsApp Business API and maps are not verified as connected.
- Financial calculations need exact money representation, immutable transaction references and reconciliation tests.
- Android package ID and release signing need production configuration.
- Add CI checks for formatting, static analysis, widget/unit tests, integration tests and Android build.
- Add database migration, backup/restore, monitoring and environment-secret procedures before pilot.

## 5. Required next sequence

1. Complete device-level UI/UX review using current app builds/screenshots on Android and iPad; capture issues and approve final design tokens.
2. Fix P0/P1 UI issues without changing approved NOOK identity or removing working flows.
3. Lock UI baseline and add regression tests.
4. Decide backend architecture and document schema/API/security contracts.
5. Implement secure backend foundation on a separate development branch.
6. Connect Manage V1 modules incrementally and verify authorization, persistence and financial correctness.
7. Only then move to broader Discover, Services and Admin production workflows.

## 6. Audit limitations

This is a source inspection, not a successful local build, emulator run, penetration test or production audit. GitHub file inspection does not execute Flutter. Device-level layout, app runtime behavior, current CI run status, asset rendering and backend deployment must be verified in an executable environment before sign-off.
