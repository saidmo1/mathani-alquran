# Recovery tooling (branch `recovery/tooling`)

The app's source tree was lost on 20 Dec 2026 when the build machine was wiped. The only
durable artifact of the app is the published APK. This directory holds a one-command
pipeline that decodes, rebuilds and signs that APK, plus an honest account of what
decompilation does and does not recover.

Nothing here touches `main`, the release, or the updater feed.

## Quick start

```bash
bash recover.sh                                  # download v1.1.14 APK, run all four stages
bash recover.sh app.apk build build,sign         # rebuild after editing smali/resources
bash recover.sh app.apk build decode             # decode only
```

Stages: `decode` (apktool d), `build` (apktool b), `sign` (uber-apk-signer), `jadx`
(Java reference sources). Tool versions are pinned in the script and downloaded on first
run into `build/tools/`, so nothing has to be installed except bash, curl, unzip and Java 11+.

## Verified on 20 Dec 2026 against v1.1.14

APK `mathani-alquran-1.1.14.apk`, sha256 `cca6c1d0dc55025660643543fa8a4c43b3c229c4fdb33832ba19e87642dcb81c`.

| stage  | result |
| ------ | ------ |
| decode | 29.6 s, full tree |
| build  | 99 s on 1 vCPU, `rebuilt.apk` 24 MB |
| sign   | 1.6 s, zipalign verified, signatures v1 + v2 + v3 |
| jadx   | 36 s, 2,567 Java files, 6 classes fail to decompile |

**Not verified:** that the rebuilt APK installs and runs. No device or emulator was
available. Treat the rebuilt artifact as structurally sound (it reassembles and signs),
not as runtime-tested.

## What comes back

- `AndroidManifest.xml` — package `com.mathanialquranapp.dnegm`, compileSdk 36, all
  permissions, activities, services, receivers and providers.
- `res/` — 1,506 resource entries, complete.
- `assets/` — 4.2 MB: Quran text/page data, adhkar, audio lists.
- `smali/` — 44,000+ classes across five dex files. The app's own code is **all in
  `classes4.dex`: 1,613 classes** (ui 896, prayer 199, core 148, data 74, widgets 38,
  reminders 28, recitation 19, domain 12, update 10, notifications 3).
- `jadx_app/` — Java reference sources for those 1,613 classes. The logic is readable:
  prayer-time calculation, recitation playback, Room/DataStore storage, the update checker.

## What does not come back

- **Compilable Kotlin/Compose.** Decompiled Compose code becomes Java full of synthetic
  lambdas and `Composer` parameters; the Compose compiler metadata is gone. The jadx tree
  is a reference to read and port from, not a Gradle source set that will compile.
- Gradle build files, dependency versions, ProGuard rules, signing config, tests, git
  history and comments.
- The app's signing key. A rebuilt APK must be signed with a new key (a debug key by
  default), and an APK signed with a different key cannot install over an existing install.
- `google-services.json` in buildable form: the Firebase values are extractable from the
  APK, but the Firebase project itself has to be managed from its console.

## Editing smali by hand

`build/apktool_out/smali_classes4/` holds the app code as smali. It is editable and
`apktool b` reassembles it, which is enough to patch behaviour or swap resources. It is
not a sane way to add a new feature of any size. For that, recover real sources (below).

## The better path

The first commit of the original repository was titled "Original AI Studio export
unchanged" — the app started as a Google AI Studio project. If that project still exists
under the owning Google account, exporting it returns the real Kotlin source and makes
this whole directory unnecessary. Ask the account owner to open aistudio.google.com and
export the project.
