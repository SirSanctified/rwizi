<!--
  Rwizi README (practice project).
  Search for "TODO" to find the parts only you can write.
  Names and paths follow the plan in the project brief, so update them wherever your code differs.

  Images used in this README:
    assets/images/            logo and illustrations, exported from the Assets page of the design canvas
    assets/images/designs/    screen designs used only by this README (export list in "Screens")
    assets/images/devtools/   your DevTools screenshots (see "Performance")
-->

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark_logo.png">
    <img src="assets/images/logo.png" alt="Rwizi" width="216">
  </picture>
</p>

<p align="center">
  <strong>Money that flows home.</strong><br>
  A Flutter practice app: send pounds from the UK, and family in Zimbabwe receives US dollars.
</p>

<p align="center">
  <a href="https://github.com/SirSanctified/rwizi/actions/workflows/ci.yml"><img src="https://github.com/SirSanctified/rwizi/actions/workflows/ci.yml/badge.svg" alt="CI status"></a>
</p>

> [!NOTE]
> Rwizi is a practice project with a made-up brand. No real money moves, and every backend call is mocked.
> I built it to rehearse a mobile take-home exercise before doing the real one.
> **TODO:** one or two sentences on what you set out to practise.

## Contents

- [Contents](#contents)
- [About](#about)
- [Screens](#screens)
- [Features](#features)
- [Run it](#run-it)
  - [What you need](#what-you-need)
  - [Steps](#steps)
  - [Test data](#test-data)
  - [No camera?](#no-camera)
- [Project structure](#project-structure)
- [Architecture](#architecture)
  - [State management](#state-management)
  - [Patterns](#patterns)
  - [Navigation](#navigation)
- [Security](#security)
  - [PIN](#pin)
  - [Identity photos](#identity-photos)
  - [What's stored where](#whats-stored-where)
  - [Limits](#limits)
- [Accessibility and adaptive layouts](#accessibility-and-adaptive-layouts)
- [Performance](#performance)
  - [Startup time](#startup-time)
  - [One thing I improved with DevTools](#one-thing-i-improved-with-devtools)
  - [The 1,000-item list](#the-1000-item-list)
- [Tests and CI](#tests-and-ci)
- [Packages](#packages)
- [Design notes](#design-notes)
  - [UX principles I applied](#ux-principles-i-applied)
  - [Designing for trust](#designing-for-trust)
  - [Palette and contrast](#palette-and-contrast)
  - [Apps I learn from](#apps-i-learn-from)
- [Assumptions and limits](#assumptions-and-limits)
- [Credits](#credits)
- [Interview prep (practice only)](#interview-prep-practice-only)

## About

Rwizi is Shona for "river". The app follows Tendai Moyo, a nurse in Leicester who sends about £150 to her mother in Mutare each month and pays school fees in Harare.

- **Sign in** with a phone number and a one-time code, then set a 6-digit PIN.
- **Identity check (flow A):** choose a document, photograph or upload it, then pass a liveness check.
- **Send money:** pick a recipient, enter pounds, see the dollars they receive with the fee and rate, approve with the PIN, then track the transfer.
- **Card and phone wallet (flow B):** add the Rwizi card to a phone wallet. This step is simulated.
- **Activity:** 1,000 seeded transfers with filters, search and a detail page.
- **Profile:** theme, Face ID or fingerprint unlock, auto-lock, and a gallery of every UI component.

## Screens

<!--
  Export these boards from the Screens page of the design canvas into assets/images/designs/
  as PNG (2x if your export offers it). Board → file name:

    Welcome → welcome.png
    OTP with SMS autofill → otp.png
    Create PIN → create_pin.png
    Lock screen after a wrong PIN → lock.png
    Dashboard → dashboard.png
    Send tab: recipient autocomplete → send_recipient.png
    Amount and quote → send_amount.png
    Approve with PIN → send_approve.png
    Result: transfer sent → result_sent.png
    Result: transfer failed → result_failed.png
    KYC intro → kyc_intro.png
    Document type → kyc_document.png
    Camera permission → kyc_permission.png
    Camera access off → kyc_camera_off.png
    Document capture: ID front → kyc_capture.png
    No camera: simulator fallback → kyc_no_camera.png
    Photo review → kyc_review.png
    Liveness check → kyc_liveness.png
    Result: liveness failed → kyc_liveness_failed.png
    Result: KYC in review → kyc_submitted.png
    Card and wallet status → card.png
    Result: card added → card_added.png
    Activity history → activity.png
    Transaction detail → transaction.png
    Profile and settings → profile.png
    Dashboard loading → dashboard_loading.png
    Dashboard error with retry → dashboard_error.png
    Activity: empty → activity_empty.png
    Activity: error → activity_error.png
    Dashboard, dark → dashboard_dark.png
    Activity, dark → activity_dark.png
    Profile, dark → profile_dark.png
    Transfer sent, dark → result_sent_dark.png
    Tablet: dashboard → tablet_dashboard.png
    Tablet: activity → tablet_activity.png
    360 dp phone at 200% text → text_200.png
    Component gallery → gallery_light.png
    Component gallery, dark → gallery_dark.png
    Foundations → foundations.png
-->

<table>
  <tr>
    <td align="center"><img src="assets/images/designs/welcome.png" alt="Welcome screen" width="200"><br><sub>Welcome</sub></td>
    <td align="center"><img src="assets/images/designs/dashboard.png" alt="Dashboard with balance, identity status and card status" width="200"><br><sub>Dashboard</sub></td>
    <td align="center"><img src="assets/images/designs/send_amount.png" alt="Amount and quote" width="200"><br><sub>Amount and quote</sub></td>
    <td align="center"><img src="assets/images/designs/result_sent.png" alt="Transfer sent" width="200"><br><sub>Transfer sent</sub></td>
  </tr>
</table>

<details>
<summary><strong>Sign-in and security</strong></summary>
<br>
<table>
  <tr>
    <td align="center"><img src="assets/images/designs/otp.png" alt="One-time code entry" width="200"><br><sub>One-time code</sub></td>
    <td align="center"><img src="assets/images/designs/create_pin.png" alt="Create a PIN" width="200"><br><sub>Create PIN</sub></td>
    <td align="center"><img src="assets/images/designs/lock.png" alt="Lock screen after a wrong PIN" width="200"><br><sub>Lock screen</sub></td>
  </tr>
</table>
</details>

<details>
<summary><strong>Sending money</strong></summary>
<br>
<table>
  <tr>
    <td align="center"><img src="assets/images/designs/send_recipient.png" alt="Recipient search with autocomplete" width="200"><br><sub>Choose a recipient</sub></td>
    <td align="center"><img src="assets/images/designs/send_approve.png" alt="Review and approve with the PIN" width="200"><br><sub>Approve with PIN</sub></td>
    <td align="center"><img src="assets/images/designs/result_failed.png" alt="Transfer failed" width="200"><br><sub>Transfer failed</sub></td>
  </tr>
</table>
</details>

<details>
<summary><strong>Identity check (flow A)</strong></summary>
<br>
<table>
  <tr>
    <td align="center"><img src="assets/images/designs/kyc_intro.png" alt="Identity check introduction" width="200"><br><sub>Introduction</sub></td>
    <td align="center"><img src="assets/images/designs/kyc_document.png" alt="Choose a document, with the upload-size error" width="200"><br><sub>Document type</sub></td>
    <td align="center"><img src="assets/images/designs/kyc_permission.png" alt="Why the camera is needed" width="200"><br><sub>Camera permission</sub></td>
    <td align="center"><img src="assets/images/designs/kyc_camera_off.png" alt="Camera access turned off" width="200"><br><sub>Camera access off</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="assets/images/designs/kyc_capture.png" alt="Capture inside a framing guide" width="200"><br><sub>Capture</sub></td>
    <td align="center"><img src="assets/images/designs/kyc_no_camera.png" alt="Fallback when there is no camera" width="200"><br><sub>No camera</sub></td>
    <td align="center"><img src="assets/images/designs/kyc_review.png" alt="Review both photos" width="200"><br><sub>Photo review</sub></td>
    <td align="center"><img src="assets/images/designs/kyc_liveness.png" alt="Liveness check with five prompts" width="200"><br><sub>Liveness check</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="assets/images/designs/kyc_liveness_failed.png" alt="Liveness check failed" width="200"><br><sub>Liveness failed</sub></td>
    <td align="center"><img src="assets/images/designs/kyc_submitted.png" alt="Identity check in review" width="200"><br><sub>In review</sub></td>
  </tr>
</table>
</details>

<details>
<summary><strong>Card and phone wallet (flow B)</strong></summary>
<br>
<table>
  <tr>
    <td align="center"><img src="assets/images/designs/card.png" alt="Card with its wallet status" width="200"><br><sub>Card</sub></td>
    <td align="center"><img src="assets/images/designs/card_added.png" alt="Card added to the phone wallet" width="200"><br><sub>Card added</sub></td>
  </tr>
</table>
</details>

<details>
<summary><strong>Activity and profile</strong></summary>
<br>
<table>
  <tr>
    <td align="center"><img src="assets/images/designs/activity.png" alt="Activity grouped by day" width="200"><br><sub>Activity</sub></td>
    <td align="center"><img src="assets/images/designs/transaction.png" alt="Transaction detail with a status timeline" width="200"><br><sub>Transaction detail</sub></td>
    <td align="center"><img src="assets/images/designs/profile.png" alt="Profile and settings" width="200"><br><sub>Profile</sub></td>
  </tr>
</table>
</details>

<details>
<summary><strong>Loading, empty and error states</strong></summary>
<br>
<table>
  <tr>
    <td align="center"><img src="assets/images/designs/dashboard_loading.png" alt="Dashboard skeletons" width="200"><br><sub>Dashboard loading</sub></td>
    <td align="center"><img src="assets/images/designs/dashboard_error.png" alt="Dashboard error with Try again" width="200"><br><sub>Dashboard error</sub></td>
    <td align="center"><img src="assets/images/designs/activity_empty.png" alt="No transfers yet" width="200"><br><sub>Activity empty</sub></td>
    <td align="center"><img src="assets/images/designs/activity_error.png" alt="Activity could not load" width="200"><br><sub>Activity error</sub></td>
  </tr>
</table>
</details>

<details>
<summary><strong>Dark mode</strong></summary>
<br>
<table>
  <tr>
    <td align="center"><img src="assets/images/designs/dashboard_dark.png" alt="Dashboard in dark mode" width="200"><br><sub>Dashboard</sub></td>
    <td align="center"><img src="assets/images/designs/activity_dark.png" alt="Activity in dark mode" width="200"><br><sub>Activity</sub></td>
    <td align="center"><img src="assets/images/designs/profile_dark.png" alt="Profile in dark mode" width="200"><br><sub>Profile</sub></td>
    <td align="center"><img src="assets/images/designs/result_sent_dark.png" alt="Transfer sent in dark mode" width="200"><br><sub>Transfer sent</sub></td>
  </tr>
</table>
</details>

<details>
<summary><strong>Tablet and large text</strong></summary>
<br>
<p>
  <img src="assets/images/designs/tablet_dashboard.png" alt="Tablet dashboard with a navigation rail" width="420">
  <img src="assets/images/designs/tablet_activity.png" alt="Tablet activity in two panes" width="420">
</p>
<p>
  <img src="assets/images/designs/text_200.png" alt="Dashboard on a 360 dp phone at 200% text" width="180">
</p>
</details>

<details>
<summary><strong>Component gallery and foundations</strong></summary>
<br>
<p>The gallery screens are tall, so they open as files: <a href="assets/images/designs/gallery_light.png">gallery, light</a> and <a href="assets/images/designs/gallery_dark.png">gallery, dark</a>.</p>
<img src="assets/images/designs/foundations.png" alt="Colours, type, components and breakpoints" width="840">
</details>

## Features

| Area                           | What Rwizi does                                                                                                                                                                                                                                                                                        |
| ------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Dashboard                      | Balance with a hide toggle that's remembered, identity status (not started, in review, verified), the card and its wallet status, quick actions and recent activity. Data comes from mock repositories through DTOs, with skeletons while loading, an error state with Try again, and pull to refresh. |
| Navigation                     | Four tabs (Home, Send, Activity, Profile), each with its own stack. Sending, the identity check, result pages and the lock screen open full-screen on top.                                                                                                                                             |
| Adaptive layouts               | Bottom bar under 600 dp, navigation rail from 600 dp, two panes from 840 dp. Works on phones from 360 dp wide.                                                                                                                                                                                         |
| One-time codes                 | Six boxes, SMS autofill, paste, a 60-second resend timer, and wrong-code and locked states.                                                                                                                                                                                                            |
| Identity check (flow A)        | Document type, a camera permission asked only when needed, capture inside a framing guide or upload (JPG, PNG or PDF up to 5 MB), retake, and a liveness check with five prompts in random order.                                                                                                      |
| Card and phone wallet (flow B) | Card screen with its wallet status and an Add to phone wallet button. Adding is simulated, with added and failed results.                                                                                                                                                                              |
| Autocomplete                   | Recipient search on the Send tab, and bank and school search when adding a recipient.                                                                                                                                                                                                                  |
| Result pages                   | Transfer sent, transfer failed, identity in review, liveness failed, card added and card not added, all from one `ResultPage`.                                                                                                                                                                         |
| Transaction history            | 1,000 seeded transfers grouped by day, with filters, search and a detail page with a status timeline.                                                                                                                                                                                                  |
| PIN and photo security         | Salted PBKDF2 PIN hash and AES-GCM encrypted photos, with the keys in secure storage.                                                                                                                                                                                                                  |
| State management               | flutter_bloc: Cubits for most features, Blocs where events need debouncing or dropping.                                                                                                                                                                                                                |
| Persistence                    | Theme choice, hide balance, settings, the PIN record and keys in secure storage. Photos stay encrypted until they're submitted.                                                                                                                                                                        |
| Platform detection             | Face ID or fingerprint wording, iOS or Material switches and dialogs, and the no-camera fallback.                                                                                                                                                                                                      |
| Dark mode                      | Follows the system, with a System, Light or Dark choice that survives restarts.                                                                                                                                                                                                                        |
| Bundled font                   | Manrope ships with the app, with tabular figures so amounts line up. Nothing is downloaded at runtime.                                                                                                                                                                                                 |
| Component library              | `packages/rw_ui`: ten components that read only from design tokens, plus an in-app gallery showing every state in light and dark.                                                                                                                                                                      |
| Accessibility                  | Text up to 200% without clipping, screen reader labels, announced liveness prompts, haptics, and calmer motion with Reduce Motion on.                                                                                                                                                                  |

## Run it

### What you need

- Flutter **TODO:** version from `flutter --version`
- Xcode **TODO:** version, for iOS
- Android Studio **TODO:** version, for Android
- **TODO:** the devices and simulators you tested on

### Steps

```bash
git clone https://github.com/SirSanctified/rwizi.git
cd rwizi
flutter pub get
flutter run
```

### Test data

Everything runs against mock repositories, so these inputs reach each state:

| Input                       | Result                                                         |
| --------------------------- | -------------------------------------------------------------- |
| OTP `123456`                | Verified                                                       |
| OTP `000000`                | Code expired, resend offered                                   |
| Any other OTP               | Wrong code; three misses lock code entry for 10 minutes        |
| Send £13.00                 | Network timeout; error page with Try again                     |
| Send more than the balance  | Insufficient funds; error page with Add money                  |
| Recipient named Test Reject | Account rejected; error page with Edit recipient               |
| Submit the identity check   | In review for 20 seconds, then verified                        |
| Upload a file over 5 MB     | Error naming the file's size and the 5 MB limit                |
| Upload a HEIC or Word file  | Unsupported file type                                          |
| Add the card to the wallet  | Adding for 2 seconds, then added                               |
| Run on a simulator          | No-camera fallback with a sample document and simulated checks |

The debug menu has switches for Fail liveness, Wallet fails, Dashboard fails, Empty account, Slow network and Offline.
**TODO:** how to open the debug menu (for example, long-press the version number in Profile).

### No camera?

On a simulator or a computer without a camera, the identity check offers a sample ID (`assets/images/sample_id_front.png` and `sample_id_back.png`, both marked SAMPLE) or an image you pick. The liveness check shows `face_placeholder.png` and simulates the five checks.

## Project structure

```text
rwizi/
├── lib/
│   ├── main.dart               start services, load saved settings, runApp
│   ├── app/
│   │   ├── app.dart            MaterialApp with light and dark themes from rw_ui
│   │   ├── app_gate.dart       AuthBloc picks onboarding, the lock screen or the tabs
│   │   ├── tab_shell.dart      IndexedStack of four Navigators, back handling
│   │   └── adaptive_shell.dart bottom bar, rail or extended rail by width
│   ├── features/               auth, pin, kyc, dashboard, send, activity, card, profile, gallery
│   │   └── <feature>/
│   │       ├── view/           screens only
│   │       └── bloc/           cubits, blocs and their states
│   └── services/               secure store, camera, permissions, files, biometrics, platform info
├── packages/
│   ├── rw_ui/                  tokens, the ten components, skeletons, ResultPage
│   └── rw_core/                models, DTOs, formatters, validators, mock repositories, crypto
├── assets/
│   ├── fonts/                  Manrope
│   └── images/                 logo and illustrations, with dark versions
├── test/                       widget and bloc tests (each package has its own test/)
└── .github/workflows/ci.yml
```

The app bundles only the image folders listed in `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/images/
    - assets/images/
```

Flutter takes the files directly inside each listed folder. So `assets/images/designs/` and `assets/images/devtools/` stay out of the app and only serve this README.

## Architecture

```text
 View ──events──▶ Bloc / Cubit ──calls──▶ Repository ──reads──▶ mock data source (JSON)
  ▲                    │                       │
  └──── new state ─────┘                       └── DTO ──maps to──▶ domain model
```

Screens hold no business logic. They read state and send events. Repositories return domain models; the JSON to DTO to model mapping lives in `rw_core`, so amounts and dates are formatted once, during mapping, and never in `build()`.

### State management

I used flutter_bloc. Cubits hold simple state; Blocs are used where events need a transformer.

| Unit                    | Kind           | What it owns                                                               | Event handling                               |
| ----------------------- | -------------- | -------------------------------------------------------------------------- | -------------------------------------------- |
| `AuthBloc`              | Bloc, app-wide | Session: signed out, needs OTP, needs PIN, locked, ready. Drives `AppGate` | Sequential                                   |
| `OtpCubit`              | Cubit          | Code entry, resend countdown, attempts left                                | —                                            |
| `PinCubit`              | Cubit          | Create, confirm and verify; lockout countdown                              | —                                            |
| `DashboardCubit`        | Cubit          | Balance, rate, statuses and recent activity; loading, error and loaded     | —                                            |
| `RecipientSearchBloc`   | Bloc           | Query to suggestions, plus a no-match state                                | Restartable after a 250 ms debounce          |
| `SendBloc`              | Bloc           | Amount, quote, rate lock, submit and signing                               | Restartable for quotes, droppable for submit |
| `ActivityBloc`          | Bloc           | Filters, search, paging; loading, empty, error and loaded                  | Droppable for the next page                  |
| `KycDocumentCubit`      | Cubit          | Document type, captures, upload checks, retakes                            | —                                            |
| `CameraPermissionCubit` | Cubit          | Not asked, explained, granted, denied, permanently denied, no camera       | —                                            |
| `LivenessBloc`          | Bloc           | Shuffled checks, progress, per-check timeout, passed or failed             | Sequential                                   |
| `CardCubit`             | Cubit          | Card status and the simulated wallet step                                  | —                                            |
| `SettingsCubit`         | Cubit          | Theme, hide balance, biometrics, auto-lock; saved to secure storage        | —                                            |

The event transformers are written in the app rather than taken from a package.

**TODO:** why you chose Bloc over Riverpod or Provider, in your own words.

### Patterns

<!--
  Where to look: Flutter's architecture guide (docs.flutter.dev/app-architecture), the Bloc architecture page
  (bloclibrary.dev/architecture), and refactoring.guru for adapter and strategy.
  What to check: open each place in your code and say what would be harder without the pattern.
-->

| Pattern              | Where                                                                                                            | Why I used it |
| -------------------- | ---------------------------------------------------------------------------------------------------------------- | ------------- |
| Repository           | `rw_core`: transfer, recipient, rate and profile repositories                                                    | **TODO**      |
| DTO and mapper       | `rw_core`: `fromJson` on each DTO and `toDomain()`                                                               | **TODO**      |
| Adapter              | `lib/services/`: camera, permissions, secure storage and biometrics behind small interfaces                      | **TODO**      |
| Strategy             | The capture source picked at run time (camera, file upload or the sample image), and the Bloc event transformers | **TODO**      |
| Dependency injection | `RepositoryProvider` and `BlocProvider` at the app root; fakes in tests                                          | **TODO**      |
| Sealed states        | Each feature's state is a sealed class, so every screen handles loading, empty, error and loaded                 | **TODO**      |

### Navigation

There's no routing package. `TabShell` keeps four `Navigator`s in an `IndexedStack`, so each tab keeps its own history. Full-screen flows use the root navigator. `AppGate` listens to `AuthBloc` and shows onboarding, the lock screen or the tabs. `PopScope` makes Android back pop the current tab's stack first. `AppLifecycleListener` locks the app after 60 seconds in the background.

## Security

### PIN

- Weak PINs such as 123456 and 111111 are rejected.
- A 16-byte salt comes from `Random.secure()`. PBKDF2-HMAC-SHA256 from the cryptography package derives a 32-byte hash with **TODO:** the iteration count you settled on. OWASP's figure for this algorithm is 600,000.
- One JSON record (version, algorithm, iterations, salt, hash) is saved in flutter_secure_storage, which uses the Keychain on iOS and Keystore-backed encryption on Android.
- Checking a PIN re-derives the hash inside `Isolate.run`, so the keypad keeps animating, then compares every byte in constant time.
- Five wrong PINs lock the app for 30 seconds, doubling each time. Ten wipe the PIN and ask for a new one-time code. The count and the locked-until time live in secure storage, so restarting the app doesn't reset them.
- Face ID or fingerprint can unlock the app, but approving a transfer always needs the PIN.
- The record stores its own parameters, so the iteration count can go up later and the PIN is re-hashed after the next unlock.

**TODO:** how long one hash takes on your test phone.

### Identity photos

1. **Key.** On first use, the app generates a 256-bit AES key and keeps it in flutter_secure_storage.
2. **Encrypt.** Each photo is encrypted with AES-GCM from the cryptography package, with a fresh 12-byte nonce per file. The nonce, ciphertext and authentication tag are written as one `.rwenc` file in the app's private temporary folder.
3. **Camera temp file.** The camera plugin saves a JPEG before handing the photo over. The app reads it into memory, encrypts it, and deletes the original straight away.
4. **Uploads.** The file type is checked from its first bytes (JPG, PNG or PDF, not just the extension), and the size against the 5 MB limit, before encrypting.
5. **Preview.** Photos are decrypted into memory only, for the review screen. Plain copies are never written back.
6. **Delete.** Files are removed after submit, on Cancel, when the identity flow closes, and in a sweep at start-up in case the app was killed mid-flow.

**TODO:** the test that proves photos are deleted when you cancel.

### What's stored where

| Data                                       | Where                                        | Protection                 |
| ------------------------------------------ | -------------------------------------------- | -------------------------- |
| Theme, hide balance, biometrics, auto-lock | flutter_secure_storage                       | Keychain or Keystore       |
| PIN record and lockout state               | flutter_secure_storage                       | Keychain or Keystore       |
| Photo encryption key                       | flutter_secure_storage                       | Keychain or Keystore       |
| Identity photos                            | `.rwenc` files in the app's temporary folder | AES-GCM, deleted after use |
| Transfers, recipients, profile             | Mock repositories in memory                  | Not stored                 |

### Limits

- A 6-digit PIN has only 1,000,000 possible values, so the lockout does most of the protecting. The salted, slow hash matters if the record is ever copied off the phone.
- The backend is mocked, so there's no real identity review, fraud check or wallet provisioning.

## Accessibility and adaptive layouts

- **Layouts:** bottom navigation under 600 dp, a navigation rail from 600 dp, and an extended rail with two panes from 840 dp.
- **Large text:** at 200%, amounts scale down to fit their line, quick actions become a list, status tiles and activity rows stack, and tab labels stop growing at 130%. See `designs/text_200.png` under [Screens](#screens).
- **Screen readers:** every control has a label, icon-only buttons included. Liveness prompts are announced as they change.
- **Feedback and motion:** each passed liveness check gives a light haptic. With Reduce Motion on, skeletons stop shimmering and progress doesn't animate.
- **Platform detection:** a `PlatformInfo` service built on `defaultTargetPlatform`, `kIsWeb` and `availableCameras()` picks Face ID or fingerprint wording, iOS or Material controls, and the no-camera fallback.

<!--
  What to check: a TalkBack and VoiceOver walk-through of sending money and the identity check,
  200% font size on a 360 dp emulator, and Flutter's guideline tests: textContrastGuideline,
  androidTapTargetGuideline, iOSTapTargetGuideline and labeledTapTargetGuideline.
-->

**TODO:** how you checked each of these, and what you fixed along the way.

## Performance

### Startup time

```bash
flutter run --profile --trace-startup -d [DEVICE_ID]
```

This writes `build/start_up_info.json`. Its `timeToFirstFrameMicros` value is the time to the first frame.

| Device   | Mode    | Time to first frame |
| -------- | ------- | ------------------- |
| **TODO** | profile | **TODO** ms         |

**TODO:** one or two sentences on what runs before the first frame and anything you moved later.

### One thing I improved with DevTools

<!--
  Where to look: the DevTools Performance view (UI and raster threads in the frame chart) and the CPU profiler.
  Good places to watch: the PIN keypad while a PIN is checked, the Activity list while flinging,
  and the first time the camera opens.
-->

**TODO:** what you saw, what you changed, and how you confirmed it.

<p>
  <img src="assets/images/devtools/before.png" alt="DevTools frame chart before the change" width="420">
  <img src="assets/images/devtools/after.png" alt="DevTools frame chart after the change" width="420">
</p>

### The 1,000-item list

Activity uses `ListView.builder` with a `prototypeItem`, so Flutter knows each row's height without laying them all out. Strings are formatted while mapping DTOs, so `build()` only places text. Rows are plain shapes with no shadows.

**TODO:** the frame times you measured while scrolling, in profile mode.

## Tests and CI

| Kind   | What it covers                                                                                       | Where                                               |
| ------ | ---------------------------------------------------------------------------------------------------- | --------------------------------------------------- |
| Unit   | Money and date formatters                                                                            | `packages/rw_core/test/formatters_test.dart`        |
| Unit   | Phone, PIN and upload validators, including file type and the 5 MB limit                             | `packages/rw_core/test/validators_test.dart`        |
| Unit   | DTO to model mapping                                                                                 | `packages/rw_core/test/mappers_test.dart`           |
| Unit   | Liveness sequence: every check passes; one check times out; a failure, then a retry with a new order | `packages/rw_core/test/liveness_sequence_test.dart` |
| Unit   | PIN hashing and photo encryption round trips                                                         | `packages/rw_core/test/crypto_test.dart`            |
| Widget | One-time code: a wrong code shows the error, the right code moves on                                 | `test/otp_flow_test.dart`                           |
| Widget | Dashboard error state: the repository throws, Try again reloads                                      | `test/dashboard_error_test.dart`                    |
| Golden | `RwStatusChip` in light and dark                                                                     | `packages/rw_ui/test/status_chip_golden_test.dart`  |

The liveness tests inject a fake clock, so a 15-second timeout runs instantly.

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
(cd packages/rw_ui && flutter test)
(cd packages/rw_core && flutter test)
```

To update the golden images after a deliberate change:

```bash
(cd packages/rw_ui && flutter test --update-goldens)
```

Fonts render slightly differently on macOS and Linux, so the golden images are made on the same operating system as CI.

`.github/workflows/ci.yml` runs the formatting check, analysis and every test suite on each push and pull request.

## Packages

| Package                                                                   | What it does                                              | Why this one                                                                      | Cost to remove                                                       |
| ------------------------------------------------------------------------- | --------------------------------------------------------- | --------------------------------------------------------------------------------- | -------------------------------------------------------------------- |
| [flutter_bloc](https://pub.dev/packages/flutter_bloc)                     | Cubits, Blocs and the widgets that rebuild from them      | Explicit states, a stable API, easy to test                                       | High: every feature's state and every screen's builders would change |
| [camera](https://pub.dev/packages/camera)                                 | Live preview and photo capture                            | Published by the Flutter team; needed for framing guides and the liveness preview | Medium: fall back to picking files, losing the guides and liveness   |
| [file_picker](https://pub.dev/packages/file_picker)                       | Picks JPG, PNG or PDF from files or photos                | One package covers documents and images; image_picker can't pick PDFs             | Low: drop uploads and keep camera capture                            |
| [permission_handler](https://pub.dev/packages/permission_handler)         | Checks and requests the camera permission, opens Settings | Tells denied apart from permanently denied on both platforms                      | Medium: two small platform channels of my own                        |
| [local_auth](https://pub.dev/packages/local_auth)                         | Face ID and fingerprint prompts                           | Published by the Flutter team                                                     | Low: PIN-only unlock still works                                     |
| [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) | Keychain and Keystore-backed key-value storage            | The allowed home for secrets and settings                                         | High: my own platform channels into Keychain and Keystore            |
| [cryptography](https://pub.dev/packages/cryptography)                     | PBKDF2, AES-GCM and Ed25519 in Dart                       | Reviewed implementations; crypto should never be hand-rolled                      | Very high: there's no safe way to replace it myself                  |

Tests use only `flutter_test` and `integration_test`, which ship with the Flutter SDK.

Written in the app instead of adding a package: routing, the code input, formatters, validators, Bloc event transformers, settings storage, skeletons, the adaptive shell and the whole component library. Copy details replaces a share sheet.

**TODO:** anything you added beyond this list, and why.

## Design notes

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark/transfer_sent.png">
    <img src="assets/images/transfer_sent.png" alt="Transfer sent illustration" width="150">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark/kyc_in_review.png">
    <img src="assets/images/kyc_in_review.png" alt="Identity in review illustration" width="150">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark/card_added.png">
    <img src="assets/images/card_added.png" alt="Card added illustration" width="150">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark/activity_empty.png">
    <img src="assets/images/activity_empty.png" alt="Empty activity illustration" width="120">
  </picture>
</p>

About one page, in my own words. The patterns I used are under [Architecture](#patterns).

### UX principles I applied

<!--
  Where to look: lawsofux.com (Fitts's, Hick's and Jakob's laws, proximity, common region),
  NN/g's 10 usability heuristics, NN/g on progressive disclosure, Apple's Human Interface Guidelines, Material 3.
  What to check in your build: where Send and Approve sit relative to the thumb, how many choices each
  screen offers at once, which money-app conventions you kept or broke, and what you hid until asked.
  Name the screen for every principle.
-->

**TODO:** three to five principles, each tied to a specific screen and what you saw when using it.

### Designing for trust

<!--
  Where to look: your Camera permission, Photo review, Liveness and Card screens, Apple's Wallet guidelines
  and Google Wallet's brand guidelines.
  What to check: at each sensitive moment, what the screen promises (encrypted, deleted, simulated,
  fee shown before you pay, PIN for every transfer) and whether the code keeps that promise.
-->

**TODO:** the wallet flow first, then the identity flow.

### Palette and contrast

| Token      | Light     | Dark      | Used for                        |
| ---------- | --------- | --------- | ------------------------------- |
| primary    | `#0D5C57` | `#5FC7B6` | Buttons, links, selected states |
| accent     | `#F29F58` | `#F5AE6E` | River lines and highlights      |
| background | `#F4F1EA` | `#0B1312` | Screen background               |
| surface    | `#FFFFFF` | `#121C1B` | Cards and sheets                |
| ink        | `#10201F` | `#E7EFED` | Main text                       |
| muted      | `#5A6B69` | `#97AAA7` | Secondary text                  |
| success    | `#1A7F52` | `#4CC98A` | Completed, verified             |
| processing | `#2E6BD6` | `#7AA7FF` | Processing, in review           |
| failed     | `#C43D35` | `#FF8A7F` | Failed, errors                  |

<!--
  Where to look: WCAG 2.2 contrast minimum (4.5:1 for text, 3:1 for large text), non-text contrast (3:1),
  WebAIM's contrast checker, and Flutter's textContrastGuideline in a widget test.
-->

**TODO:** why these colours suit a money app, and the contrast ratios you measured in both themes, including any pair that failed and what you changed.

### Apps I learn from

<!--
  Where to look: send money for real with two or three of Wise, Monzo, Revolut, Mukuru or Cash App.
  Time a send from opening the app to the confirmation, note what loads first, and how each shows fees,
  status and errors. Name screens, not adjectives.
-->

**TODO:** two or three apps, with one specific thing each does well for friendliness and one for performance.

## Assumptions and limits

- Flow A is the identity check, and flow B adds the card to a phone wallet. **TODO:** confirm or correct this reading.
- The wallet step is simulated. Apple's and Google's official wallet buttons have to start their real provisioning flows, so the mock uses a neutral Add to phone wallet button and says on screen that it's simulated.
- The liveness check is a mockup with no face detection. Each check passes after two seconds, and the debug menu can force a timeout.
- The backend is a set of mock repositories returning JSON. Nothing persists between launches except settings, the PIN record and keys.

**TODO:** what you'd change with a real backend and more time.

## Credits

- [Manrope](https://github.com/sharanda/manrope), bundled under the SIL Open Font License 1.1.
- Logo and illustrations drawn for this project.
- Interface icons: **TODO:** for example, Material Icons, which ship with Flutter.

**TODO:** your name, GitHub and LinkedIn.

## Interview prep (practice only)

> [!IMPORTANT]
> Delete this section before you submit the real exercise.

Questions to be able to answer without notes:

1. Why Bloc rather than Riverpod or Provider? When do you reach for a Bloc instead of a Cubit?
2. Why no routing package? What happens when someone presses Android back three tabs deep?
3. Follow one identity photo from the shutter to deletion. What if the app is killed halfway?
4. How is the PIN stored and checked? What does the salt protect against, and why compare in constant time?
5. How many PBKDF2 iterations did you settle on, and how did you decide?
6. How does the 1,000-item list stay smooth? What did the frame chart show?
7. How do you test a 15-second liveness timeout without waiting 15 seconds?
8. What broke at 200% text, and how did you fix it?
9. Which package would you remove first, and what would it cost?
10. What changes when the mock repositories are replaced by a real API?