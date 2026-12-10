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

