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