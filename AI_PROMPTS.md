# AI usage log

This project was built with AI assistance. Every prompt that shaped the code
is logged below, in order.

## Entry #1 — GitHub Copilot (earlier, accidental session)

GitHub Copilot was used first against an earlier version of this spec, before
this session started — this was unintentional (the user hadn't meant to start
coding yet). There is no prompt record from that session to quote. Based on
auditing the files it left behind, here is what it produced:

- A correct feature-first `lib/features/notices/{data,domain,presentation}`
  layout, with `presentation` never importing `data` — matching the brief's
  folder/layering rule.
- `Notice` as a `freezed` + `json_serializable` model matching the brief's
  JSON shape (`title_en`/`title_bn`/`body_en`/`body_bn`/`published_at`/
  `is_read`, optional `link`).
- A `NoticesRepository` domain interface plus a `DioNoticesRepository` backed
  by a Dio `Interceptor` (`MockNoticesApi`) that answers `GET /notices`
  (with `?filter=unread`), `POST /notices/{id}/read`, and
  `POST /notices/read-all` from `assets/mock/notices.json`, with a 5-second
  delay, an offline check via `connectivity_plus`, and read flags persisted
  with `shared_preferences` (and a `kSimulateEmpty` flag for the empty state).
- `assets/mock/notices.json` with the brief's first 5 notices plus 7 more
  fictional ones (12 total, English + Bangla, two with a `link` field).
- `assets/translations/en.json` / `bn.json` covering essentially every string
  the UI needed, including keys for a debug-failure switch and a language
  toggle that were never wired up.
- A `riverpod_annotation` `NoticesController` (`AsyncNotifier<NoticesState>`)
  implementing optimistic mark-read and mark-all-read with rollback,
  double-tap protection (`savingIds` / `isMarkingAllRead`), and logic to keep
  a just-opened notice visible in the Unread filter until the next refresh.
- `NoticesPage` with filter chips (All/Unread + category), an unread-count
  badge, a "Mark all read" action, skeleton loading, empty/error views, an
  `AnimatedSize` in-place expand-to-read card, and a mouse-draggable
  `RefreshIndicator` for web.
- A theme (`AppTheme` + `AppSpacing` `ThemeExtension`) using the brief's exact
  palette, with light and dark variants.

What was broken or missing when the audit started:
- The generated files for the whole `presentation` layer
  (`notices_controller.g.dart`, `notices_state.freezed.dart`) were never
  committed/generated, so the project didn't build until `build_runner` was
  re-run.
- The debug failure switch described in the brief ("a small debug switch
  makes the next load or save fail once") didn't exist anywhere — only the
  offline-via-`connectivity_plus` path could trigger an error.
- The language-toggle strings (`switchLanguage`) existed in the translation
  files but no button called `context.setLocale(...)` anywhere.
- The relative-time formatter for `published_at` hard-coded `"Mon" → 2 days
  ago` and `"Sun" → 1 day ago`, which is only correct if you open the app on
  a Wednesday.
- `README.md` was still the default `flutter create` boilerplate; no
  `AI_PROMPTS.md` existed.
- The repository had zero commits — nothing had been committed yet.

Verdict: the architecture and most of the required behavior were sound and
worth keeping, so this session **fixed in place** rather than rebuilding —
see the commit history for the specific fixes (debug failure switch wired
through the domain interface, language toggle, relative-time fix, formatting,
docs, and the missing generated files).

## Entry #2 — User, this session (verbatim)

A previous AI assistant (GitHub Copilot) already worked in this folder and may have left the project half-built, inconsistent, or broken. Your job is to AUDIT everything, then FIX or REBUILD so the final project fully meets the spec below. The full brief with wireframes is in ./brief.pdf — read ALL of it first, including the wireframe images on pages 1 and 2.

## Step 1 — Audit first, don't code yet
- Inspect the whole folder: pubspec.yaml, lib/, assets/, test/, git status and git log, any generated files.
- Run `flutter pub get`, `dart run build_runner build -d` (if codegen is used) and `flutter analyze`.
- Give me a short report in simple English: what exists, what works, what is broken, what is missing vs the spec, and whether the existing code is worth keeping. Then recommend either "fix in place" or "clean rebuild" and proceed with your recommendation. If you rebuild, delete Copilot's leftover files cleanly — don't leave dead code. Do NOT delete brief.pdf or the .git folder.

## My environment (important)
- Windows 11 on ARM64 (Snapdragon). Flutter 3.50.3 stable, Dart 3. JDK 21 configured.
- NO Android emulator (not supported on Windows ARM) and NO Android phone. I test with `flutter run -d edge` (web). Everything must work on web and stay Android-compatible.
- Pull-to-refresh must work with a mouse drag on web (configure ScrollBehavior dragDevices to include mouse).
- I am a beginner. After each phase, explain briefly what you built and why, so I can understand and defend every file in an interview.

## Goal
A single-screen student notice board. Unread notices stand out. Tapping a notice expands it IN PLACE (no detail screen) and marks it read instantly (optimistic). A failed save rolls back kindly: the item becomes unread again and a snackbar offers Retry. No raw error text ever shown to the user.

## Required stack & rules (strict)
- flutter_riverpod + riverpod_annotation with code generation (riverpod_generator), go_router, dio, freezed (+ json_serializable), easy_localization, shared_preferences. Latest mutually compatible versions.
- Feature-first folders: lib/features/notices/{data,domain,presentation}. Presentation must NEVER import from the data layer — only domain. Wire implementations through Riverpod providers.
- Bangla + English via easy_localization (assets/translations/en.json, bn.json). NO hard-coded user-facing strings. Language toggle in the app bar.
- All colours and spacing from the theme (theme file + spacing ThemeExtension or constants). Light AND dark mode. Palette: primary #0891B2, light tint #E6F6FA, ink #0F2530, error #E5484D.
- Mood: calm, clear, scannable. Read items fade back (reduced opacity).
- Unread obvious WITHOUT colour alone: bold title + "New" text label + dot.
- Mock data only. No real API keys. `flutter analyze` clean, code formatted with `dart format .`.

## Mock API
- Dio interceptor/mock adapter answering from a local JSON asset (assets/mock/notices.json), with a 5-second delay (brief says 0.5s in one place and 5s in the States section — use 5s, keep it one constant, note the decision in README).
- Endpoints:
  - GET /notices → 200 { server_time, notices: [...] }
  - GET /notices?filter=unread → same shape, only is_read == false
  - POST /notices/{id}/read → 200 { id, is_read: true }
  - POST /notices/read-all → 200 { updated: <count> }
- Read flags kept in memory inside the mock (next GET reflects them) AND persisted with shared_preferences so they survive app restart.
- No random errors. A visible debug switch in the UI makes the NEXT load OR NEXT save fail exactly once.
- Offline → error: mock checks connectivity (e.g. connectivity_plus) and throws a network error when offline, so "Wi-Fi off → error → reconnect → Retry works" is demonstrable.
- Empty state: a clearly commented flag in the mock (e.g. `const bool kSimulateEmpty = false;`) to trigger it.

## Mock data
- Exactly 12 notices in assets/mock/notices.json. Use the 5 from the brief exactly, plus 7 realistic fictional ones in the same shape (id, category classes/exams/general, title_en, title_bn, body_en, body_bn, published_at, is_read). Mix read/unread. 1–2 may have a "link" field.

## Screens & states (match the wireframes)
1. Notices list: "Notices" title, "Mark all read" action, unread count badge, filter chips All / Unread + category chips (Exams / Classes / General), cards with icon, title, time · category, "New" label.
2. Notice opened in place: card expands (AnimatedSize) to show body; marked read immediately; badge counts down at once.
3. Save failed: rollback to unread + SnackBar "Couldn't mark as read" with RETRY. Same rollback for "Mark all read".
- Loading: skeleton placeholders visible for the full 5s.
- Empty: "No notices yet" view. Unread filter empty: "You're all caught up".
- Error: "Couldn't load notices / Check your connection and try again" + Retry.
- Pull to refresh.

## Behaviour details
- Optimistic read on open and for Mark all read, both with rollback.
- Double-tap protection (in-flight ids; disable Mark all read while pending).
- In the Unread filter, keep a just-opened card visible until refresh so the expand isn't jarring; explain in README.
- Use go_router even with one screen.

## Bonus (only after everything above works)
- Swipe to mark read/unread with Undo.
- Attachment chip when a notice has a link.

## Git & phases
- Keep or initialise git with a proper .gitignore. Make at least 3 meaningful commits as you go (e.g. audit/cleanup + foundation, core feature, polish + docs). Don't rewrite existing history.
- After each phase run `flutter analyze` and fix every issue.
- At the end, run `flutter run -d edge` if you can, or tell me exactly what to check manually for each state.

## Deliverables
- README.md: how to run (incl. build_runner and `flutter run -d edge`), how to trigger each state (loading / empty / error / rollback), architecture with folder tree, key decisions, what was cut, what I'd do with more time, a Screenshots section with placeholders.
- AI_PROMPTS.md: AI usage log. Entry #1: note that GitHub Copilot was used first with an earlier version of the spec (it was an accident; summarise what it produced based on your audit). Entry #2: THIS prompt verbatim. Append every later prompt I send you, numbered, with a one-line note of what it produced.

Start with the Step 1 audit report.

**What it produced:** This audit, the "fix in place" fixes (debug failure
switch wired through the domain layer, app-bar language toggle, a correct
weekday-based relative-time calculation, regenerated codegen files,
formatting), this README, and this AI usage log.

## Entry #3 — User, interactive QA session (summarised)

After the initial build, the user walked through the running app in
`flutter run -d edge` state by state, asking for Bengali/English guidance on
how to trigger and screenshot each one (loading, empty, "You're all caught
up", save-failed/rollback, offline error, Bangla locale, dark mode), and
asked that any real bug found along the way be fixed without making them
investigate it themselves.

**What it produced:**
- Found and fixed a real, reproducible crash: switching to the Bangla locale
  threw "No MaterialLocalizations found" / "No CupertinoLocalizations found".
  Root cause was that this Flutter SDK ships Material/Cupertino widgets as
  separate `material_ui` / `cupertino_ui` packages rather than bundling them
  into `flutter_localizations`' own exports, so `context.localizationDelegates`
  alone wasn't enough. Fix: explicitly added
  `GlobalMaterialLocalizations.delegate`, `GlobalWidgetsLocalizations.delegate`,
  and `GlobalCupertinoLocalizations.delegate` in `main.dart` (with `hide`
  clauses to resolve the resulting ambiguous-import), and added `cupertino_ui`
  as an explicit `pubspec.yaml` dependency. (Commit `9d758ef`.)
- Diagnosed and fixed an unrelated file-corruption incident in `lib/main.dart`
  (it had been externally overwritten with stale placeholder code) by
  re-reading and restoring it, after the user asked to handle it
  independently ("tmi check kre sob thik thak kro").
- Walked the user through Edge DevTools techniques: phone-size device
  emulation, Network-tab offline simulation (toggle Offline only *after* the
  app has loaded, never reload while offline), and Application → Storage →
  "Clear site data" to reset the mock's persisted read-flags for a clean
  retest.
- Verified every required state live, including the debug failure switch,
  single-notice and "Mark all read" rollback, and offline recovery via Retry.
- Captured real screenshots for all 10 items in the README's Screenshots
  checklist and added them to a new `screenshots/` folder, replacing the
  placeholder checkboxes.
- Re-ran `dart format .`, `flutter analyze` (clean), and `flutter test` (all
  passing) after these changes.
