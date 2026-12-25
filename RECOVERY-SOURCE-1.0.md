# Mathani source, 1.0 export (15 Nov 2026) — archive

This branch archives the only real source tree of the Mathani Al-Quran app that still
exists. It is **not** the source of the published 1.1.14 build, and it is **not** the
base the app is being developed on.

## What this is

- `mathani-source-1.0-as-received.zip` — exactly the file the app's owner sent on
  25 Dec 2026. Unmodified.
- `mathani-source-1.0-buildable.zip` — the same tree with the two fixes below, so it
  compiles and packages.

Facts about it, checked, not assumed:

| | source 1.0 (this archive) | published app 1.1.14 |
| --- | --- | --- |
| applicationId | `com.mathanialquran.dnegm` | `com.mathanialquranapp.dnegm` |
| namespace | `com.example` | `com.mathanialquranapp.dnegm` |
| versionCode / versionName | 1 / "1.0" | 37 / "1.1.14" |
| Kotlin files | 40 | 1,613 compiled classes in `classes4.dex` |
| assets | 1.6 MB | 4.2 MB |

## What 1.1.14 has that this source does not

- **Prayer times and adhan** — 199 classes: `LocalPrayerCalculator`, `PrayerClock`,
  `PrayerMethod`, `PrayerHighLatitude`, `HijriDate`, `PrayerDeviceLocation`,
  `PrayerAlerts` + `PrayerAlertReceiver`, `PrayerAudioService`/`Policy`/`Mode`/`Choice`/
  `Diagnostics`/`TestAlarm`, `PendingPrayerAudioPlayer`, `PrayerAdhanActivity`,
  `PrayerAdhanCatalog`, `AdhanReliability`, `PrayerTimesScreen`, plus `assets/audio/adhan2.mp3`.
- **Recitation** — `RecitationService`, `RecitationController`, `RecitationAudio`,
  `RecitationResumeStore`, `RecitationState`, `Reciter`, `Reciters`, `ReciterPickerSheet`
  (18 reciters).
- **Adhkar audio** — `AdhkarAudioService`, `AdhkarAudioReceiver`, `AdhkarAudioScheduler`,
  `AdhkarAudioRules`, `AdhkarAudioCatalog`, `AdhkarAudioDiagnostics`, `AdhkarAudioEvent`,
  plus 8 clips under `assets/audio/adhkar/`.
- **In-app updater** — `UpdateChecker`, `UpdateInstaller`, `UpdateManifest`,
  `UpdateManifestParser`, `UpdateVerifier`, `UpdateVersionRules`, `UpdateDialog`,
  `UpdateViewModel`, FileProvider.
- **Crashlytics and analytics** — `core/crash/CrashKeys`, `core/analytics/AppAnalytics`.
- **Prayer widget** — `PrayerTimesWidget`, `PrayerTimesWidgetReceiver`,
  `PrayerWidgetRefreshWorker`, `PrayerWidgetRow` (this source only has the dhikr widget).
- **Bilingual UI** — `core/i18n/AppLang`, used by every screen in 1.1.14.
- `reminders/NightWindow`.

Rebuilding these on this base is an estimated 6–8 weeks of one full-time engineer, and
the device-tuned parts (exact alarms, OEM battery killing, adhan reliability) would not
come back at the same quality, because they encode weeks of on-device testing.

## The export does not compile as delivered

`MainActivity.kt` (lines 242–243) calls `viewModel.getCachedMushafPage(page)` and
`viewModel.preloadSurroundingPages(page)`. Neither function exists anywhere in the
export: it was taken mid-edit. `MushafReaderScreen` already declares both as parameters,
so only the view-model side was missing.

In the buildable zip these are implemented as:

- an in-memory `ConcurrentHashMap<Int, MushafPageData>` cache, filled by
  `observeMushafPage`;
- `getCachedMushafPage` returning the cached page or null;
- `preloadSurroundingPages` warming the neighbouring pages through `quranRepository`.

That is **new code, written on 25 Dec 2026**, not recovered original code. It is marked
with a comment in `NoorQuranViewModel.kt`.

The project also expects `debug.keystore` at the repo root (`signingConfigs.debugConfig`),
which the export does not include. A throwaway debug key makes it build:

```bash
keytool -genkeypair -v -keystore debug.keystore -storepass android -keypass android \
  -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
  -dname "CN=Android Debug,O=Android,C=US"
```

## Building it

Toolchain verified on 25 Dec 2026:

- JDK 17 (Temurin 17.0.13)
- Gradle 9.3.1 (the wrapper jar is not in the export; run Gradle directly)
- Android Gradle Plugin 9.1.1, Kotlin 2.2.10, KSP
- Android SDK: platform 36.1, build-tools 36.0.0, platform-tools

```bash
export JAVA_HOME=/path/to/jdk17 ANDROID_HOME=/path/to/android-sdk
echo "sdk.dir=$ANDROID_HOME" > local.properties
gradle --no-daemon --max-workers=1 \
  -Dorg.gradle.jvmargs="-Xmx1300m -XX:MaxMetaspaceSize=400m" \
  -Pkotlin.compiler.execution.strategy=in-process :app:assembleDebug
```

**The heap setting matters.** With `-Xmx700m` the build dies inside `mergeExtDexDebug`
with `DexArchiveMergerException` and an empty message; `-Xmx1300m` builds cleanly.
First build took about 10 minutes on one vCPU, the next one 14 seconds.

Verified output (25 Dec 2026): `app-debug.apk`, package `com.mathanialquran.dnegm`,
versionCode 1, versionName 1.0, 28,119,295 bytes,
sha256 `63908dce6167c3be11d2ed70bf156c014b8c95ddb76db9d234654afde8c18433`,
signed with the throwaway debug key (SHA-256 `ed243727…`).

## Signing

No release key exists for this project and none was created. The release keystore that
signed 1.1.14 (certificate SHA-256 `267798fb…1967b`) was lost with the build machine.
The app owner holds the password but not the file, and a password cannot reconstruct a
private key. Creating a replacement release key is the owner's decision.
