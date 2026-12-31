# Fieldlog

[Engineering evidence and source links](docs/engineering-evidence.md)

A two-screen Flutter app for logging shop visits when signal comes and goes. Record the shop and outcome, add an optional note or shop-front photo, and see today's visits newest first.

[Watch the offline save and automatic sync (16 seconds, MP4)](https://raw.githubusercontent.com/yogesh0333/idb/main/docs/fieldlog.mp4)

<p>
  <img src="docs/form.png" width="30%" alt="Log visit form with four outcomes">
  <img src="docs/pending.png" width="30%" alt="Sunrise Mart still pending after an offline restart">
  <img src="docs/synced.png" width="30%" alt="Two synced visits, including a camera photo">
</p>

## Run

Use Flutter 3.44.0 with Dart 3.12 or a compatible newer SDK. Start an Android emulator or iOS simulator with the corresponding Flutter toolchain installed. From the repository root, run

```sh
flutter run
```

Choose the mobile device if prompted. The first build needs internet to fetch dependencies. No accounts, API keys or separate server are required.

## Try losing signal

1. Disable both Wi-Fi and mobile data. Wait for **Offline** at the top of the list.
2. Tap **Log visit**, enter a shop, select an outcome and tap **Save visit**. The new entry shows **Pending**.
3. Force-stop the app and reopen it while offline. The visit is still there.
4. Restore connectivity. The entry changes to **Syncing** and then **Synced**.

To test a server error while connected, tap **Online**, turn on **Simulate server failure**, dismiss the sheet and save another visit. It should show **Retrying**. Turn the switch off to retry immediately. The switch resets on restart. **Sync now** also lets you skip the retry delay.

## How it works

- [Storage](lib/visits.dart) saves the visit, photo bytes, UUID and pending state in one SQLite insert. The form waits for that write before closing. If it fails, the draft stays on screen. The list uses local midnight boundaries, while the queue covers every day.
- [Sync](lib/sync.dart) sends one visit at a time. The local stub records one receipt per UUID, so replaying a request after a lost acknowledgement is safe. **Synced** means this stub acknowledged the visit. No data leaves the device and there is no remote backup.
- [Scheduling](lib/log_controller.dart) checks for work on save, startup, reconnection and while the app is running. Failed attempts keep their next retry time in SQLite. Delays start at 5 seconds, double after each failure and cap at 5 minutes. One failing visit does not block other visits.

## Checks

```sh
flutter analyze
flutter test
```

The [queue tests](test/sync_test.dart) use temporary SQLite files to check persistence across restart and midnight, retry timing, concurrent saves and duplicate acknowledgements. The [form test](test/visit_form_test.dart) covers validation and a failed local write.

I built this with Codex and checked the Android profile build on a Pixel 4a emulator running Android 16. I tested an offline cold restart, automatic sync after reconnecting, camera capture and a simulated outage. I haven't run the iOS target.

## What I'd change next

I'd replace the stub with an authenticated endpoint that accepts the visit UUID as an idempotency key. Then I'd schedule retries with the operating system so visits can upload even when the agent closes the app. Today, unsent visits wait safely in SQLite until the app runs again.
