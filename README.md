# Field Visits

[Watch the 12-second app walkthrough (MP4)](https://raw.githubusercontent.com/Voidmonk16/field-visits/main/demo.mp4)

An Android app for recording shop visits with intermittent signal. The two core screens are **Visits** and **Log visit**.

- **Visits** lists today’s visits newest first, with each visit’s sync status and totals for the day.
- **Log visit** takes a shop name, one outcome and an optional note.
- **Home** opens first with today’s activity, sync progress, three recent visits and **Continue draft** when a draft exists.
- Tap a visit to see its note, delivery attempts, errors and acknowledgement time in a detail sheet.

## Run on Android

With Flutter and the Android SDK installed, start an Android emulator or connect a phone with USB debugging enabled. Run this command from the repository root.

```sh
flutter run
```

Tested on Windows with Flutter 3.44.3 and Dart 3.12.2. If prompted, select the Android target. If none appears, run `flutter devices` and check that the emulator has finished booting.

The first build may take a few minutes and needs internet for uncached dependencies. Flutter fetches packages automatically. The generated Drift code is included. Once installed, FV works offline without an account or server.

## Try a dropped connection

1. On **Home**, tap **Online** at the top right and select **Offline** in **Signal simulator**. Airplane mode alone won’t affect the in-app server.
2. Tap **Log visit**, enter **Pine Market**, select **Follow-up**, add **Return Tuesday** and tap **Save visit**. Tap the **Waiting** row to check the note, attempts and last error. Dismiss the sheet.
3. Save another visit. Open **Visits**, tap **Offline** and select **Online**. Both rows should become **Synced** automatically.
4. Switch back to **Offline** and save a third visit. After **Saved on device**, choose **Force stop** in Android’s **App info** for Field Visits. Reopen the app. The visit should appear once. The simulator resets to Online, so it may already be synced.

| Other simulator modes | Expected behaviour for a new visit |
|---|---|
| Slow | **Syncing** times out after 15 seconds and schedules a retry. |
| Server error | Attempts increase automatically. Switch to Online to retry pending visits immediately. |
| Rejecting | **Needs attention** persists until you switch to Online, open the visit and tap **Retry**. |
| Commit then drop response | Leave this mode selected. The server stores the visit on attempt one and acknowledges the same ID on attempt two. |

## Design in brief

Flutter renders the screens. Riverpod connects them to Drift streams backed by SQLite.
The visit row is also its queue entry, so a single write saves both the visit and its pending delivery.
The client reuses the visit ID as the idempotency key on every retry.
**Saved on device** confirms a local commit. **Synced** confirms server acknowledgement.
The sync worker runs only in the foreground.

```text
lib/data/   SQLite tables and visit repository
lib/sync/   Sync engine, retry policy and fake server
lib/state/  Riverpod providers and controllers
lib/ui/     Screens and widgets
test/       Storage, sync, retry and widget tests
```

## Verification

`flutter analyze` reported no issues. All 26 tests passed with `flutter test`.

### Failure cases and the tests that cover them

The crash tests reopen a database file. The double-tap test submits the same ID twice.

| Failure | Handling | Test file | Test name |
|---|---|---|---|
| Crash after save | SQLite retains the committed row on reopen. | [visit_repository_test.dart](test/visit_repository_test.dart) | `persistence across reopen uses a file-backed database` |
| Crash mid-upload | Startup requeues interrupted uploads. | [sync_engine_test.dart](test/sync_engine_test.dart) | `startup recovers syncing visits after file reopen` |
| Lost response after commit | The server recognizes the retried ID. | [sync_engine_test.dart](test/sync_engine_test.dart) | `sync lost response retry creates one server visit` |
| Server errors | Persist the next retry with capped backoff. | [sync_engine_test.dart](test/sync_engine_test.dart) | `sync server errors persist capped backoff` |
| Rejected payload | Stop automatic retries and show the reason. | [sync_engine_test.dart](test/sync_engine_test.dart) | `sync invalid payload fails without a retry loop` |
| Save during upload | Check the queue again before going idle. | [sync_engine_test.dart](test/sync_engine_test.dart) | `sync visit saved during active sync is eventually delivered` |
| Hung request | Time out, release the claim and continue. | [sync_engine_test.dart](test/sync_engine_test.dart) | `sync request timeout is retryable and releases the claim` |
| Double-tap Save | Repeated submissions share one primary key. | [visit_repository_test.dart](test/visit_repository_test.dart) | `in-memory SQLite double save with the same ID produces one visit` |

### Manual checks

I tried each simulator mode. Pending visits synced automatically when I switched back to **Online**. Reopening the app also reset the simulator to **Online** and triggered sync. Rejected visits synced after I tapped **Retry** while online. I was already over the suggested hour, so I kept these checks brief.

## Limits

- Sync runs only in the foreground. The fake server forgets its records on restart.
- Rejected visits can be retried but cannot be edited. There is no authentication handling.
- Losing or wiping the phone loses unsynced visits.
- Manual clock changes can affect which visits appear in today’s list.

The core is complete. I skipped the optional shop-front photo.

## Time taken

This took roughly five to six hours, well over the suggested hour. Planning and research before any code took about two hours. Android setup and a Gradle download problem took 30–40 minutes. Codex built the app in about 45 minutes. Testing on the emulator, including an adb connection problem, took one to two hours, and the README, review and deployment took about 45 minutes more.

## What I’d change next

I’d add a read-only history view. The queue already processes visits from earlier days, but the list only shows today. If a shop visit is rejected just before midnight, the agent should still be able to find it and retry it the next morning.
