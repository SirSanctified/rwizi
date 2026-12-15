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
> I set out to practise Flutter from the basics up and to carry my React Native experience over. More in [Why I built it](#why-i-built-it).

## Contents

- [Contents](#contents)
- [About](#about)
- [Why I built it](#why-i-built-it)
  - [MVVM in this project](#mvvm-in-this-project)
  - [Thinking in money terms](#thinking-in-money-terms)
  - [What's next: a Java and Spring Boot backend](#whats-next-a-java-and-spring-boot-backend)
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
  - [Navigation](#navigation)
- [Security](#security)
  - [PIN](#pin)
  - [Identity photos](#identity-photos)
  - [What's stored where](#whats-stored-where)
  - [Limits](#limits)
- [Accessibility and adaptive layouts](#accessibility-and-adaptive-layouts)
- [Performance](#performance)
  - [Startup time](#startup-time)
  - [Palette and contrast](#palette-and-contrast)
- [Credits](#credits)

## About

Rwizi is Shona for "river". The app follows Tendai Moyo, a nurse in Leicester who sends about £150 to her mother in Mutare each month and pays school fees in Harare.

- **Sign in** with a phone number and a one-time code, then set a 6-digit PIN.
- **Identity check (flow A):** choose a document, photograph or upload it, then pass a liveness check.
- **Send money:** pick a recipient, enter pounds, see the dollars they receive with the fee and rate, approve with the PIN, then track the transfer.
- **Card and phone wallet (flow B):** add the Rwizi card to a phone wallet. This step is simulated.
- **Activity:** 1,000 seeded transfers with filters, search and a detail page.
- **Profile:** theme, Face ID or fingerprint unlock, auto-lock, and a gallery of every UI component.

## Why I built it

I set out to practise the basics of Flutter, from laying out a widget tree to state management, the common design patterns and MVVM. The main idea was to bring my React Native experience over to Flutter, so for each screen I asked how I would have done it in React Native, then found the Flutter way.

| In React Native                   | In Rwizi                                                                  |
| --------------------------------- | ------------------------------------------------------------------------- |
| Flexbox (`View`, `flexDirection`) | `Row`, `Column`, `Expanded`, `Flexible` and `Stack`                       |
| `useState` in a component         | `setState` in a `StatefulWidget`                                          |
| `FlatList`                        | `ListView.builder`                                                        |
| React Context                     | `InheritedWidget`, which `RepositoryProvider` and `BlocProvider` build on |
| A Zustand store                   | A Cubit: methods change the state, and widgets rebuild from it            |
| React Navigation stacks and tabs  | `Navigator`, with one per tab in an `IndexedStack`                        |
| A theme object                    | `ThemeData`, with the design tokens in `RwTokens`, a `ThemeExtension`     |

### MVVM in this project

- **Model:** the domain models and repositories in `rw_core`, which is pure Dart and knows nothing about Flutter.
- **View:** the widgets in each feature's `view/` folder. They draw the state and call methods, and hold no business logic.
- **ViewModel:** the Cubit or Bloc. Its immutable state is everything the view needs, so a screen can be tested by giving it a state.

[Architecture](#architecture) shows how these connect.

### Thinking in money terms

The project made me think about money the way a payments app has to:

- Amounts are whole pence and cents, stored as integers, never as doubles.
- The exchange rate stays a string, and converting pounds to dollars is integer maths, rounded once at the end.
- A quote holds for 30 minutes. When it runs out, the transfer is declined and the person sees a new rate, so nobody pays a price they didn't see.
- Every transfer carries a reference that doubles as an idempotency key, so a retry after a timeout returns the first result instead of sending twice.
- A timeout means "we didn't hear back", not "it failed", and the screen tells the person nothing was confirmed.
- Approving a transfer always needs the PIN, even with Face ID on.

### What's next: a Java and Spring Boot backend

While writing the app, I became keen to write its backend in Java with Spring Boot, because the hard parts of money handling live on the server. These are the problems I'd want it to get right:

- **The same person on two phones** sending the same transfer at the same moment. Each phone makes its own reference, so idempotency keys alone won't catch it. The balance check and the debit have to happen as one step, using a row lock or a version column, so two requests can never spend the same money.
- **Retries:** idempotency keys stored under a unique constraint, so a repeated request gets the first answer back.
- **A double-entry ledger:** every transfer writes matching debit and credit entries, and the balance comes from the entries rather than a number that's edited in place.
- **Money types:** minor units as `long`, or `BigDecimal` with an explicit rounding mode, and never `double`.
- **Quotes on the server:** stored with their expiry, so the server, not the app, decides whether a rate still holds.
- **Database transactions** at the right isolation level, with tests that fire the same request from several threads at once.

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
| Component library              | `packages/rw_ui`: components that read only from design tokens, plus an in-app gallery showing every state in light and dark.                                                                                                                                                                          |
| Accessibility                  | Text up to 200% without clipping, screen reader labels, announced liveness prompts, haptics, and calmer motion with Reduce Motion on.                                                                                                                                                                  |

## Run it

### What you need

- Flutter **3.50.2**
- Xcode, for iOS
- Android Studio, for Android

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

The debug menu on the relevant screens has switches for Fail liveness, Wallet fails, Dashboard fails, Empty account, Slow network and Offline.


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
    - assets/mock/
```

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

### Navigation

There's no routing package. `TabShell` keeps four `Navigator`s in an `IndexedStack`, so each tab keeps its own history. Full-screen flows use the root navigator. `AppGate` listens to `AuthBloc` and shows onboarding, the lock screen or the tabs. `PopScope` makes Android back pop the current tab's stack first. `AppLifecycleListener` locks the app after 60 seconds in the background.

## Security

### PIN

- Weak PINs such as 123456 and 111111 are rejected.
- A 16-byte salt comes from `Random.secure()`. PBKDF2-HMAC-SHA256 from the cryptography package derives a 32-byte hash with **600,000:** the iteration count you settled on. OWASP's figure for this algorithm is 600,000.
- One JSON record (version, algorithm, iterations, salt, hash) is saved in flutter_secure_storage, which uses the Keychain on iOS and Keystore-backed encryption on Android.
- Checking a PIN re-derives the hash inside `Isolate.run`, so the keypad keeps animating, then compares every byte in constant time.
- Five wrong PINs lock the app for 30 seconds, doubling each time. Ten wipe the PIN and ask for a new one-time code. The count and the locked-until time live in secure storage, so restarting the app doesn't reset them.
- Face ID or fingerprint can unlock the app, but approving a transfer always needs the PIN.
- The record stores its own parameters, so the iteration count can go up later and the PIN is re-hashed after the next unlock.



### Identity photos

1. **Key.** On first use, the app generates a 256-bit AES key and keeps it in flutter_secure_storage.
2. **Encrypt.** Each photo is encrypted with AES-GCM from the cryptography package, with a fresh 12-byte nonce per file. The nonce, ciphertext and authentication tag are written as one `.rwenc` file in the app's private temporary folder.
3. **Camera temp file.** The camera plugin saves a JPEG before handing the photo over. The app reads it into memory, encrypts it, and deletes the original straight away.
4. **Uploads.** The file type is checked from its first bytes (JPG, PNG or PDF, not just the extension), and the size against the 5 MB limit, before encrypting.
5. **Preview.** Photos are decrypted into memory only, for the review screen. Plain copies are never written back.
6. **Delete.** Files are removed after submit, on Cancel, when the identity flow closes, and in a sweep at start-up in case the app was killed mid-flow.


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

## Performance

### Startup time

```bash
flutter run --profile --trace-startup -d [DEVICE_ID]
```

This writes `build/start_up_info.json`. Its `timeToFirstFrameMicros` value is the time to the first frame.

| Device                           | Mode    | Time to first frame |
| -------------------------------- | ------- | ------------------- |
| **Pixel 8 Pro android emulator** | profile | **1882325** ms      |


<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark_transfer_sent.png">
    <img src="assets/images/transfer_sent.png" alt="Transfer sent illustration" width="150">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark_kyc_in_review.png">
    <img src="assets/images/kyc_in_review.png" alt="Identity in review illustration" width="150">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark_card_added.png">
    <img src="assets/images/card_added.png" alt="Card added illustration" width="150">
  </picture>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/images/dark_activity_empty.png">
    <img src="assets/images/activity_empty.png" alt="Empty activity illustration" width="120">
  </picture>
</p>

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

## Credits

- [Manrope](https://github.com/sharanda/manrope), bundled under the SIL Open Font License 1.1.
