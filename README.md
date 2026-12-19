# HobbyHub

A Flutter mobile application for tracking personal hobbies and skills, logging practice sessions, saving learning resources, and discovering other users' hobbies.

**Student:** Mohamed Furqan (E173120)
**Module:** CI6330 Mobile Application Development — Coursework 2 (2026/2027)
**Institution:** Kingston University / ESoft

---

## Overview

HobbyHub is an individual Flutter coursework project in the **Entertainment and Lifestyle** domain. It lets users:

- Create and manage hobbies/skills with categories and proficiency levels (1–5)
- Record practice sessions with dates, durations, notes, and optional photos
- Save useful learning resources (links, articles, video tutorials) associated with skills and sessions
- Discover other users' shared skills with search, category, and location filters
- Track activity statistics and view custom proficiency visualisations on a personalised dashboard

The application uses **Flutter** and **Dart**, **Firebase Authentication** and **Cloud Firestore**, **Riverpod** for state management, and **GoRouter** for navigation.

---

## Features

### Core (Module 01–03)
- Email/password registration, login, logout, password reset
- Auth-aware routing (protected screens redirect to login)
- User profile with display name, bio, location, and Base64 avatar

### Skills (Module 04–05)
- Full CRUD for personal skills: name, category (Arts and Crafts, Music, Photography, Gardening, Cooking, Sports and Recreation, Collecting, DIY and Making), proficiency (1–5), description
- Duplicate skill name prevention
- Per-skill "Discoverable" toggle for cross-user sharing
- Discovery screen: browse discoverable skills from other users, search by name, filter by category and owner location

### Sessions (Module 06)
- Full CRUD for practice sessions: associated skill (required), title, date (past/today only), duration (1–1440 min), notes, optional photo
- Session history with filter-by-skill
- Sessions sorted newest-first; denormalized `skillName` for historical accuracy

### Offline & Sync (Module 07)
- Firestore SDK persistence — cached reads and queued writes work offline
- Real-time connectivity detection (DNS + Firestore reachability probe)
- Sync status indicator (Online / Syncing / Offline) in the AppBar
- Contextual sync banner on the dashboard when offline / syncing
- Safe logout: flush pending writes with a 5-second timeout, force-logout option

### Resources (Module 08)
- Full CRUD for learning resources: type (Website, Article, Video Tutorial), title, URL, description, linked skill (required), optional linked session
- Open resource URL in external browser (`url_launcher`)
- Resources appear on the linked skill detail screen and session detail screen
- URL format validation; skill/session ownership validation

### Dashboard & Custom Components (Module 09)
- Home dashboard (`/home`) as post-login landing
- Personalised header (time-of-day greeting, avatar, display name, date)
- Summary cards: Total Skills, Total Sessions, Total Practice Time, This Week
- Quick Actions: Add Skill, Log Session, Discover, Resources
- **Skill Proficiency Visualizer** — `CustomPainter`-drawn horizontal segmented bar per skill with gradient fill, tick marks at 20/40/60/80%, level label, and numeric badge
- **Session Activity Timeline** — `CustomPainter`-drawn vertical timeline with filled dot for newest entry, outlined dots for older, and session cards
- Welcome state for new users with no data
- Bottom navigation shell (ShellRoute + Material 3 NavigationBar): Home · Skills · Sessions · Discover · Profile

---

## Technology Stack

| Layer | Technology |
|---|---|
| Framework | Flutter (Dart) |
| State management | Riverpod (with `riverpod_annotation` codegen) |
| Routing | GoRouter (with `ShellRoute` for bottom nav) |
| Backend | Firebase Authentication + Cloud Firestore |
| Local persistence | Firestore SDK offline persistence (no separate local DB) |
| HTTP / URL | `url_launcher` |
| Image handling | `image_picker`, `image_cropper` (Base64 storage in Firestore) |
| Date formatting | `intl` |
| Connectivity | `connectivity_plus` + custom DNS/Firestore probe |

---

## Architecture

Layered architecture with clear separation:
lib/
├── core/
│ └── providers/ # Riverpod providers and notifiers
├── data/ # Repositories (Firestore access)
│ ├── auth/
│ ├── connectivity/
│ ├── discovery/
│ ├── resource/
│ ├── session/
│ ├── skill/
│ └── user/
├── domain/ # Immutable models and result types
│ ├── auth/
│ ├── dashboard/
│ ├── resource/
│ ├── session/
│ ├── skill/
│ └── user/
└── presentation/ # Screens, widgets, and UI components
├── auth/
├── dashboard/
│ └── widgets/ # DashboardHeader, DashboardSummaryCard, SkillProficiencyVisualizer, SessionActivityTimeline, QuickActionsRow
├── discovery/
├── resource/
├── session/
├── shared/
│ └── widgets/ # AppButton, AppTextField, SyncStatusIndicator
├── skill/
└── user/

text

**Data flow:**
- UI widgets → Riverpod providers → Repositories → Firestore
- Firestore streams flow back through providers to UI (live updates)
- Business logic lives in repositories and providers — never in UI widgets
- State: `AsyncValue<T>` pattern (`AsyncLoading` / `AsyncData` / `AsyncError`)

---

## Database and Backend

**Firestore structure:**
users/{uid}/
{ displayName, email, bio, location, photoUrl (Base64), createdAt, updatedAt }

users/{uid}/skills/{skillId}/
{ userId, name, category, proficiencyLevel, description, isDiscoverable, createdAt, updatedAt }

users/{uid}/sessions/{sessionId}/
{ userId, skillId, skillName, title, sessionDate, durationMinutes, notes, imageBase64, createdAt, updatedAt }

users/{uid}/resources/{resourceId}/
{ userId, title, description, resourceType, url, skillId, skillName, sessionId, sessionTitle, createdAt, updatedAt }

text

**Security rules** (`firestore.rules`):
- Owner-only write/delete for profile and all subcollections
- Authenticated read on user profiles (for discovery owner info)
- Collection-group read on `skills` where `isDiscoverable == true` (for discovery)
- Resource subcollection: owner-only CRUD

**Indexes required for discovery** (both collection-group scope):
- `skills` collection group: `isDiscoverable` (Asc)
- `skills` collection group: `isDiscoverable` (Asc) + `category` (Asc)

---

## Installation and Setup

### Prerequisites
- Flutter SDK (3.x) installed
- Dart SDK (3.x)
- Android Studio / Android SDK for Android builds
- A Firebase project with Authentication (Email/Password) and Firestore enabled
- Firebase CLI (`npm install -g firebase-tools`) for rules deployment

### Setup Steps
1. Clone the repository:
   ```bash
   git clone <repo-url>
   cd hobby_hub