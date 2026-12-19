# HobbyHub – Local Skill Exchange & Activity Tracker

> CI6330 Mobile Application Development Coursework 2  
> Student ID: E173120 | Kingston University London

## Overview
HobbyHub is a Flutter mobile application enabling hobbyists to track skills, journal sessions, and discover local peers. Built with offline-first architecture and Firebase backend.

## Tech Stack
- **Framework:** Flutter 3.41.9 / Dart 3.11.5
- **State Management:** Riverpod (code-generated)
- **Backend:** Firebase (Auth, Firestore)
- **Architecture:** Clean Architecture (Presentation → Domain → Data)
- **Offline Strategy:** Firestore Native Persistence (baseline)

## Project Structure
lib/
 -core/ # Theme, constants, utils
 -data/ # Repositories, DTOs, data sources
 -domain/ # Entities, use cases, validators
 -presentation/ # Screens, widgets, providers, navigation


## Setup
1. Clone repository
2. Run `flutter pub get`
3. Run `dart run build_runner build --delete-conflicting-outputs`
4. Configure Firebase via `flutterfire configure` (see [Firebase Setup Guide](docs/firebase-setup.md))
5. Run `flutter run`

## Dependencies
See [docs/dependencies.md](docs/dependencies.md) for full list with justifications (CW-44).

## Development Modules
| Module | Status | Description |
|--------|--------|-------------|
| 01 – Foundation | ✅ Complete | Project setup, architecture, Firebase init, theme |
| 02 – Authentication | ⏳ Pending | Registration, login, session management |
| ... | ... | ... |

## Academic Integrity
I have read and accepted all points in the Academic Integrity / Similarity Declaration 2026/7.

## Module 08 — Resource Management and Sharing

### Features
- Save, view, edit, and delete hobby-related resources (Website, Article, Video Tutorial).
- Associate each resource with an existing skill (required) and optionally with a session of that skill.
- Open resource URLs in the external browser.
- Linked resources appear on the skill detail and session detail screens.
- Full CRUD with client-side validation (title required, URL format checked) and server-side ownership validation.
- Firestore security rules enforce owner-only access on `users/{uid}/resources/{resourceId}`.

### Scope decision
- **URL-only resources.** No document uploads. This keeps the offline architecture consistent with Module 07 (Firestore-only, no dual storage) and avoids a Firebase Storage billing/configuration dependency. The `ResourceType` enum is designed so document types can be added later without a data migration.

### Offline behaviour
- Resource metadata (title, description, type, URL, linked skill/session, timestamps) is cached by Firestore and available offline after first online read.
- Create, edit, and delete operations work offline and sync automatically on reconnect (Firestore SDK write queue; idempotent per document reference — no duplicates).
- Sync state is shown via the global `SyncStatusIndicator` in the AppBar (Online / Syncing / Offline).

### Known limitations
- **URL content is not cached offline.** Only metadata is available offline. Opening a link while offline shows a browser/OS network error; the app does not claim URL content works offline.
- **Offline reads require prior online access.** Firestore caches documents only after they have been read at least once online.
- **Last-write-wins conflict resolution** (Firestore SDK default; consistent with Module 07).
- **No per-resource sync badge** — resources rely on the global sync indicator (consistent with skills/sessions).
- **Dangling skill/session references.** If a linked skill or session is deleted, the resource remains (no cascade delete) and displays "Unknown skill" / "Unknown session" until edited to re-link. This matches the denormalized `skillName`/`sessionTitle` design.

## Module 09 — Dashboard and Custom UI Components

### Features
- **Home dashboard** (`/home`) as the post-login landing screen.
- **Bottom navigation shell** (`ShellRoute` + Material 3 `NavigationBar`) with 5 tabs: Home · Skills · Sessions · Discover · Profile.
- **Personalised header** — time-of-day greeting, avatar (photo or initials), display name, date, profile shortcut.
- **Summary cards** — Total Skills, Total Sessions, Total Practice Time, This Week's practice time.
- **Quick Actions row** — Add Skill, Log Session, Discover, Resources.
- **Hobby Overview** — the custom Skill Proficiency Visualizer showing up to 5 recent skills.
- **Recent Sessions** — the custom Session Activity Timeline showing up to 3 recent sessions.
- **Contextual sync banner** — appears below Quick Actions when offline or syncing, with a Retry button; hidden when online.
- **Welcome state** — friendly onboarding for new users with no skills/sessions/resources.
- **Redesigned Profile screen** — card-based layout with hero avatar, About/Location cards, grouped actions (Edit Profile, My Resources, Log Out).

### Custom components (Module 09)
1. **Skill Proficiency Visualizer** — `CustomPainter`-drawn horizontal segmented bar per skill. Draws a rounded track, gradient fill proportional to `proficiencyLevel` (1–5), four tick marks at 20/40/60/80% to segment the five levels, plus a level label and numeric badge. Accessible via `Semantics` label. Supports empty state and long skill names (tooltip).
2. **Session Activity Timeline** — vertical timeline with a `CustomPainter`-drawn connecting line, filled dot for the newest entry, outlined dots for older entries, and cards showing title, skill, date, duration. Supports empty state.

### Activity statistics — definitions
- **Total Skills** — `skills.length`
- **Total Sessions** — `sessions.length`
- **Total Practice Time** — sum of `durationMinutes` across all sessions; formatted as `Xh Ym`
- **This Week** — sum of `durationMinutes` for sessions with `sessionDate` within the last 7 days (rolling window); plus count of sessions in that window
- **Most recently practised skill** — `skillName` of the newest session (sessions are ordered by `sessionDate` desc)
- **Recent skills** — first 5 skills (ordered by `createdAt` desc)
- **Recent sessions** — first 3 sessions (ordered by `sessionDate` desc)
- **Average proficiency** — mean of `proficiencyLevel` across skills (0.0 when no skills)

All statistics are calculated client-side by `DashboardStats.fromData` from the existing Firestore-cached streams. No new queries, no hardcoded values.

### Offline behaviour
- All dashboard data comes from the existing Firestore-cached streams (skills, sessions, resources).
- Offline: dashboard shows cached stats, Visualizer, and Timeline; sync banner appears with a Retry button; AppBar chip shows `Offline`.
- Offline create/edit/delete for skills, sessions, and resources all succeed and queue for sync.
- Discovery tab is not available offline (collection-group query — consistent with Module 07 limitation).

### Navigation
- `ShellRoute` wraps `/home`, `/skills`, `/sessions`, `/discovery`, `/view-profile` with a persistent bottom `NavigationBar`.
- Detail/add/edit routes (`/skills/add`, `/skills/:id`, `/sessions/add`, `/sessions/:id`, `/resources`, `/edit-profile`, etc.) are outside the shell — full-screen, no bottom nav.
- Post-login redirect goes to `/home`.

### Offline write fix (Module 09)
Three repository fixes were required to make offline create/edit reliable:
1. `collection.add()` → `collection.doc().set()` in `createSkill`, `createSession`, `createResource` — `add()` generates IDs server-side and blocks offline; `doc().set()` generates IDs locally and queues immediately.
2. Pre-write validation queries (`hasDuplicateName`, `_validateSkillOwnership`, `_validateSessionOwnership`) now use `GetOptions(source: Source.cache)` with a timeout — they read from cache instead of waiting for the server.
3. `updateSkill`/`updateSession`/`updateResource` no longer call `getX()` after the update — they return the model directly. `getSkill`/`getSession`/`getResource` are now cache-first (cache hit instant, server fallback with timeout).
4. `DeleteSkillNotifier.delete` / `DeleteSessionNotifier.delete` now return the result, and the detail screens use the returned value instead of re-reading provider state (which could re-create an autoDispose provider in `AsyncLoading`).