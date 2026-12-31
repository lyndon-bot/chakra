# Environment Plan — Zen Monkey Wellness Simulator

**Status:** Approved for Router handoff on 2026-12-29. Phase 0 is complete through P0.7 and signed off by the Approver on 2026-12-29. The Phase 1 Approver checkpoint was signed off on 2026-12-30 (P1.9 schema v2 and P1.12 dataset accepted); Phase 2 is authorized.  
**Target:** WSL2-native KVM Android emulation under DeepSeek Harness.  
**Repository:** existing `lyndon-bot/chakra` (product name: Zen Monkey).  
**Companions:** [PLAN.md](PLAN.md), [ANALYTICS.md](ANALYTICS.md), [RISK.md](RISK.md), [PROFILE_EXTRACT.md](PROFILE_EXTRACT.md), [agents/README.md](agents/README.md).

This file supersedes the environment commands in the Planner Handoff v2.0 where the handoff is stale or inconsistent. The corrections are listed in §6.

---

## 1. Environment guardrails

1. Run the app **fully offline at runtime**. No `INTERNET` permission in the release APK/main manifest, no network dependency, no cloud sync. Per D-34, Flutter debug/profile tooling manifests retain the standard development permission for hot reload/VM service; never ship or audit those as release.
2. Use **FVM 4.4.1 with Flutter 3.41.9** (Dart 3.11.5). Do not auto-upgrade Flutter during v1.0.
3. Use **OpenJDK 17**. The host currently has JDK 21 as well; pin `JAVA_HOME` and Flutter's JDK explicitly.
4. Install **Android platform 36** and **build-tools 35.0.0**. Flutter 3.41.9's template defaults to
   `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24`, AGP 8.11.1, Gradle 8.14, and KGP 2.2.20.
   The handoff's platform 34/build-tools 34.0.0 set is insufficient for this Flutter version. The
   emulator remains the API 34 `Pixel_8_API_34` AVD named in the handoff.
5. Never run `wsl --shutdown` from inside this WSL session. It terminates the active agent session.
   The Approver must run it from Windows PowerShell when the host restart is required.
6. Never commit raw personal health data. The supplied `Workout.pdf` is stored locally at
   `private/profile/Workout.pdf` (mode 600) and `/private/` is gitignored.
7. Runtime analytics is local Dart/Drift code derived from local logs. Python 3.12.3 and
   `pypdf` 7.0.1 are already available for offline planning/profile scripts; they are **not**
   shipped and must not become runtime dependencies. No external analytics service or network call
   is added to the environment; local UI events are an in-app D-24 feature, not a service.

---

## 2. Current state (probed 2026-12-29)

| Area | Observation | Status |
|---|---|---|
| Windows host | Windows 10.0.26300.10251 (Windows 11 family) | OK |
| WSL | WSL 2.6.3.0, kernel 6.6.87.2, WSLg 1.0.71; Ubuntu 24.04.1 LTS running as WSL **version 2** | OK |
| Virtualization CPU flags | CPU virtualization flag match count (vmx/svm) = 32 | OK |
| `/dev/kvm` | Present as `root:kvm`, mode `crw-rw----`; current user has **read/write** | Passed P0.2b |
| `kvm` group | Current user `lyn-bot` is a member (HOST-1 completed) | Passed P0.2b |
| `.wslconfig` | Present at `/mnt/c/Users/lyndo/.wslconfig` with `[wsl2] nestedVirtualization=true` | P0.1 staged; P0.2b passed |
| Resources | WSL has 31 GiB RAM, 16 CPUs, 8 GiB swap; disk `1007G` total, `894G` free | OK; do not unnecessarily cap |
| Java | OpenJDK 21.0.13.1 remains; user-local **Temurin 17.0.21.1+2** installed at `~/.local/lib/jvm/jdk-17`; `JAVA_HOME` persisted in `.bashrc` | P0.3 complete |
| Android tooling | Installed under `~/Android`: platform-tools 37.0.3, platform 36, build-tools 35.0.0, emulator 37.3.10, API 34 google_apis/x86_64 image rev 14; NDK 28.2.13676358 and CMake 3.22.1 auto-installed for the Flutter build | P0.3 complete |
| QEMU/build deps | Base packages, QEMU/libvirt, clang, cmake, ninja, GTK/GLU and runtime libs installed | P0.2 complete |
| Flutter tooling | FVM 4.4.1; Flutter 3.41.9 / Dart 3.11.5 under FVM; doctor reports no issues | P0.4 complete |
| VS Code | WSL remote extensions Dart-Code.dart-code 3.150.0 and Dart-Code.flutter 3.150.0 installed; window connected to WSL (server commit 5333c1dd) | P0.5 complete |
| Git | `origin` = `git@github.com:lyndon-bot/chakra.git`; branch `main`; initial commit `22da88f`; `gh` CLI absent | P1.0/P1.6 |
| Repository hygiene | `.gitignore` currently ignores `*.lock`, including `pubspec.lock` (B-002) | Fix in P1.0 |
| Profile input | `private/profile/Workout.pdf` (personal, gitignored); see PROFILE_EXTRACT.md | Local only |

---

## 3. Version lock

| Component | Pin | Notes |
|---|---|---|
| Windows host | Windows 11 build 26300+; WSL 2.6.3.0 | Nested virtualization supported |
| Ubuntu | 24.04 LTS (currently 24.04.1) | WSL distro version 2 |
| FVM | **4.4.1** | Install via the official versioned installer script |
| Flutter | **3.41.9** | Stable tag; released 2026-04-30; archive SHA-256 `cf2631dde02570733921a530f47a96abe896b5e334682d2743c29530ea88bb2e`. Current stable at plan date is 3.50.4; intentionally not used (it requires AGP 9/Gradle 9). |
| Dart | **3.11.5** | Bundled with Flutter 3.41.9 |
| Java | **Temurin 17.0.21.1+2** (user-local) | `JAVA_HOME=/home/lyn-bot/.local/lib/jvm/jdk-17`; apt install was blocked by unavailable sudo |
| Android cmdline-tools | **24.0.0**, Linux archive build `17093898` (SHA-1 `004febf4fc1c08a429c3a8bb9811ce5b48c69652`) | Corrects handoff build 11076708 (rev 12.0); local license-check shim B-004 |
| Android SDK platform | **Android 36**, rev 2 | Required by Flutter 3.41.9 template |
| Android build-tools | **35.0.0** | AGP 8.11.1 default/minimum |
| Android platform-tools | **37.0.3** stable | Use stable, not 37.0.4 dev |
| Android emulator | **37.3.10** stable | Use stable, not 37.4.5 dev |
| Android NDK | **28.2.13676358** | Auto-installed by Flutter 3.41.9 Gradle build |
| Android SDK CMake | **3.22.1** | Auto-installed for the Flutter native build (system CMake 3.28 remains) |
| AVD system image | `system-images;android-34;google_apis;x86_64` rev **14** | Matches `Pixel_8_API_34` |
| Android Gradle Plugin | **8.11.1** | Flutter 3.41.9 template default |
| Gradle | **8.14** | Flutter 3.41.9 template default |
| Kotlin Gradle Plugin | **2.2.20** | Flutter 3.41.9 template default |
| App Android SDK | `compileSdk = 36`, `targetSdk = 36`, `minSdk = 24` | Flutter 3.41.9 defaults; see D-02 in PLAN.md |
| VS Code remote extensions | `ms-vscode-remote.remote-wsl` 1.104.7; `Dart-Code.dart-code` 3.150.0; `Dart-Code.flutter` 3.150.0 | Remote extension host is `WSL: Ubuntu`; server commit `5333c1dd` |
| Dart packages | Locked in `pubspec.lock` at P1.0/P1.6 | Commit the lockfile; do not ignore it |
| FVM marker | `.fvmrc` committed; `.fvm/` ignored | `.fvmrc` pins `3.41.9` |
| Offline analysis helpers | Python 3.12.3 + `pypdf` 7.0.1 (already installed) | Planning/Data Analyst scripts only; not shipped and not a runtime dependency |

Do **not** upgrade Flutter, AGP, Gradle, JDK, Android platform, or build-tools independently. If a
dependency requires a newer tool, open a Bug and obtain Approver approval for a coordinated bump.

---

## 4. Phase 0 setup

### 4.1 Host `.wslconfig` (P0.1 staging; Approver-assisted)

Current WSL already has 31 GiB / 16 CPUs. The handoff's `memory=8GB`/`processors=4` sample would
reduce that capacity and risks OOM during Gradle + emulator + VS Code use. Stage only the required
setting and keep the current host allocation:

```ini
[wsl2]
nestedVirtualization=true
```

On Windows PowerShell (not inside WSL), create/edit the file:

```powershell
notepad "$env:USERPROFILE\.wslconfig"
```

Do **not** restart yet. The restart is batched with the `kvm` group change in §4.3 to avoid two
session-terminating restarts. If the host later needs a cap, it must not go below 8 GiB / 4 CPUs
without Approver approval. See D-01 in PLAN.md.

### 4.2 Base packages, KVM/QEMU, and KVM group (P0.2)

```bash
sudo apt update
sudo apt install -y \
  curl wget unzip git zip ca-certificates gnupg xz-utils \
  clang cmake ninja-build pkg-config libgtk-3-dev libglu1-mesa \
  qemu-system-x86 libvirt-daemon-system libvirt-clients \
  libnss3 libnspr4 libxcomposite1 libxcursor1 libxi6 libxtst6 \
  libxrandr2 libpulse0 libgbm1 libasound2t64

sudo adduser "$USER" kvm
```

The extra X11/Pulse/GBM packages are common Android emulator runtime dependencies on Ubuntu 24.04.
`libgtk-3-dev` also pulls a number of GUI libraries. If the emulator reports another missing
runtime library, treat it as a Bug and install only the named library.

### 4.3 Batched WSL restart — HOST-1 (Approver)

This is a **host-side action and a hard stop for the current agent session**. Save/commit any
work first. From Windows PowerShell:

```powershell
wsl --shutdown
```

Then reopen the Ubuntu shell and reconnect DeepSeek Harness. No agent may run this command from
inside WSL. After reconnecting, continue with §4.4.

### 4.4 KVM verification (P0.2 fail-fast gate)

```bash
id -nG | tr ' ' '\n' | grep -x kvm
test -r /dev/kvm && test -w /dev/kvm && echo "KVM read/write OK"
ls -l /dev/kvm
```

P0.2 passes only when the user is in `kvm` and `/dev/kvm` is read/write. The actual Android Emulator
`emulator -accel-check` test is part of §4.5 because the emulator package is not installed until
then. Any failure after HOST-1 is escalated before spending time on P0.3+; the fallback is §5.

### 4.5 Java 17 and Android SDK (P0.3)

```bash
sudo apt install -y openjdk-17-jdk
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export PATH="$JAVA_HOME/bin:$PATH"
java -version

export ANDROID_HOME="$HOME/Android"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/build-tools/35.0.0:$PATH"

mkdir -p "$ANDROID_HOME"
curl -fL https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip -o /tmp/commandlinetools.zip
unzip -q /tmp/commandlinetools.zip -d "$ANDROID_HOME/cmdline-tools"
mv "$ANDROID_HOME/cmdline-tools/cmdline-tools" "$ANDROID_HOME/cmdline-tools/latest"

sdkmanager --version
yes | sdkmanager --licenses --sdk_root="$ANDROID_HOME"
sdkmanager --sdk_root="$ANDROID_HOME" \
  "platform-tools" \
  "platforms;android-36" \
  "build-tools;35.0.0" \
  "emulator" \
  "system-images;android-34;google_apis;x86_64"
sdkmanager --list_installed --sdk_root="$ANDROID_HOME"
```

This assumes `$ANDROID_HOME/cmdline-tools` does not already contain `latest`. On a fresh machine
the archive extracts one `cmdline-tools` directory and renames cleanly. If the directory already
exists, back it up first rather than moving onto it.

Make the environment persistent for normal shells. Append to `~/.bashrc`:

```bash
export JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
export ANDROID_HOME="$HOME/Android"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$HOME/fvm/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$ANDROID_HOME/build-tools/35.0.0:$JAVA_HOME/bin:$PATH"
```

Then `source ~/.bashrc`. Worker shells that are not interactive must source this file or receive
equivalent exports. The Router should verify `java -version`, `echo "$ANDROID_HOME"`, and
`sdkmanager --version` in the worker shell before dispatching P0.3 work.

Verify the emulator acceleration now that the emulator binary exists:

```bash
"$ANDROID_HOME/emulator/emulator" -accel-check
```

It must report KVM as usable. If it fails after `/dev/kvm` was read/write, stop and escalate:
see the fallback in §5. Do not boot an AVD on software emulation.

### 4.6 FVM and Flutter 3.41.9 (P0.4)

Install FVM 4.4.1 with the versioned official installer:

```bash
curl -fsSL https://fvm.app/install.sh | bash -s -- 4.4.1
export PATH="$HOME/fvm/bin:$PATH"
fvm --version
fvm install 3.41.9
fvm spawn 3.41.9 doctor -v
```

`fvm spawn 3.41.9 ...` runs a Flutter command with that cached SDK before a project exists. This
is the supported way to run doctor during Phase 0. Configure the SDK and JDK explicitly:

```bash
fvm spawn 3.41.9 config --android-sdk "$ANDROID_HOME"
fvm spawn 3.41.9 config --jdk-dir "$JAVA_HOME"
fvm spawn 3.41.9 doctor -v
```

Accept `Android Studio` as `[!]` and Chrome/Linux desktop tooling as `[✗]`; this is an Android-only
CLI-managed project. `Flutter` and `Android toolchain` must be `[✓]`.

### 4.7 VS Code remote configuration (P0.5)

Install the Dart and Flutter extensions on the **WSL: Ubuntu** remote, not the Windows extension
host. Use the Extensions view's "Install in WSL: Ubuntu" action or the VS Code CLI while connected
to the remote.

After the first project is created (P0.7 for the smoke project; P1.0 for the real project), FVM
should create/manage the workspace SDK setting. The only valid Flutter setting is:

```json
{
  "dart.flutterSdkPath": ".fvm/flutter_sdk"
}
```

Do **not** add the handoff's non-existent `flutter.sdkPath` key. FVM 4 exposes `.fvm/flutter_sdk`
and updates `.vscode/settings.json`; its generated value must resolve to the pinned SDK (FVM may
render it as a `.fvm/versions/...` path in some versions). If the setting is missing, run
`fvm use 3.41.9` in the project root and reopen the window. The Dart SDK is resolved from that
Flutter SDK.

Verification: open the project in a WSL window, confirm the status bar shows `WSL: Ubuntu`, then
use the Command Palette → `Flutter: Run Flutter Doctor`. The full device check occurs after the
AVD is booted in P0.6/P0.7.

### 4.8 AVD creation and boot (P0.6)

```bash
avdmanager list device | grep -i "pixel_8"
echo "no" | avdmanager create avd \
  -n Pixel_8_API_34 \
  -k "system-images;android-34;google_apis;x86_64" \
  -d pixel_8
emulator -list-avds

nohup emulator -avd Pixel_8_API_34 -no-snapshot -no-boot-anim \
  > /tmp/zen-monkey-emulator.log 2>&1 &
adb wait-for-device
until [ "$(adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do sleep 2; done
adb devices
```

Expected result: `adb devices` lists `emulator-5554 device`. If WSLg/GPU rendering fails, record
the log and retry with `-gpu swiftshader_indirect`; do not change the emulation path unless the
KVM check itself failed. The AVD name and image are part of the environment lock.

### 4.9 Smoke test (P0.7)

Use a scratch project, not the product repository:

```bash
mkdir -p "$HOME/scratch"
fvm spawn 3.41.9 create --org com.lyndonbot.smoke "$HOME/scratch/smoke_test"
cd "$HOME/scratch/smoke_test"
fvm use 3.41.9
fvm flutter doctor -v
fvm flutter run -d emulator-5554
```

Acceptance: the app launches on the emulator and hot reload works. `fvm spawn` and `fvm use` prove
the pinned SDK; the smoke project must not be committed to the product repository. The Approver
then checks the P0.7 + P0.8 gate.

### 4.10 Evidence to record after Phase 0

Record these results in [PROGRESS.md](agents/PROGRESS.md) and update this file's tables with the
resolved patch versions:

- `wsl --version`, `wsl -l -v`, `groups`, `/dev/kvm` permissions.
- `java -version`, `sdkmanager --list_installed`, `emulator -accel-check`.
- `fvm --version`, `fvm list`, Flutter/Dart versions from `flutter doctor -v`.
- VS Code extension versions and the actual Dart/Flutter extension host.
- AVD name/image/revision, emulator log path, `adb devices` output.
- Smoke test launch + hot reload evidence.

---

### 4.11 Phase 0 execution evidence (2026-12-29)

| Check | Result |
|---|---|
| HOST-1 / KVM | User `lyn-bot` in `kvm`; `/dev/kvm` read/write; HOST-1 completed by Approver |
| WSL | WSL 2.6.3.0, kernel 6.6.87.2, WSLg 1.0.71, Windows 10.0.26300.10251 |
| JDK | Temurin 17.0.21.1+2 at `~/.local/lib/jvm/jdk-17`; JAVA_HOME persisted |
| Flutter/FVM | Flutter 3.41.9 / Dart 3.11.5; FVM 4.4.1; `flutter doctor` = no issues |
| Android SDK | platform-tools 37.0.3, platform 36, build-tools 35.0.0, emulator 37.3.10, API 34 google_apis/x86_64 rev 14 |
| Build deps | NDK 28.2.13676358, Android SDK CMake 3.22.1 (auto-installed) |
| Emulator | `emulator -accel-check` = KVM version 12 usable; AVD `Pixel_8_API_34`; `adb devices` = `emulator-5554 device` |
| VS Code | Dart-Code.dart-code 3.150.0, Dart-Code.flutter 3.150.0 installed in WSL remote; server commit `5333c1dd` |
| Smoke test | Scratch app built/installed/launched on emulator; hot reload `Reloaded 1 of 748 libraries in 329ms`; before/after screenshots at `/tmp/zen-smoke-before.png` and `/tmp/zen-smoke-after.png` |
| License check | All 8 SDK licenses accepted; local compatibility shim B-004 required for Flutter's legacy license-summary parser |

---

## 5. Fallback — Windows-host emulator + ADB bridge

Activate this **only** if KVM access/acceleration fails after HOST-1 and the failure is accepted by
the Approver. This is not the planned path.

Windows side (PowerShell; do not bind to untrusted networks):

```powershell
adb -a nodaemon server start bind 0.0.0.0:5037
```

WSL side:

```bash
export ADB_SERVER_SOCKET=tcp:$(awk '/nameserver/ {print $2; exit}' /etc/resolv.conf):5037
adb kill-server
adb connect <Windows-Host-IP>:5037
```

Requirements and impacts:

- Install the **same `platform-tools` build** on both sides. Version drift causes intermittent
  disconnects. Record `adb --version` on both sides.
- Expect 10–20% higher hot reload latency; note this in RISK.md.
- Windows platform-tools are currently absent; the fallback adds a Windows download and firewall
  scoping step. Limit ADB exposure to the WSL NAT interface/trusted host, not the public network.
- The AVD would run on Windows, not WSL. The Pixel 8 API 34 AVD expectation still applies.
- The app itself must remain local-only; the release artifact must never gain `android.permission.INTERNET` (D-34 permits only the debug/profile tooling permission).

---

## 6. Corrections to the Planner Handoff v2.0

| Handoff text | Problem | Resolution in this plan |
|---|---|---|
| Flutter 3.41.9 with `platforms;android-34`, `build-tools;34.0.0` | Flutter 3.41.9 defaults to compileSdk/targetSdk 36 and AGP 8.11.1, which requires build-tools 35.0.0+ | Install platform 36 and build-tools 35.0.0; keep the API 34 AVD. See D-02. |
| `emulator -accel-check` in P0.2 | Emulator binary is only installed in P0.3 | P0.2 gates on `/dev/kvm` read/write; P0.3 runs `emulator -accel-check`. |
| `export PATH=ANDROIDHOME/...:ANDROID_HOME/...` | Missing `$`, wrong variable names, missing `$HOME` interpolation | Corrected exports in §4.5. |
| `mv cmdline-tools/* cmdline-tools/latest/` | Can try to move the newly-created `latest` directory into itself | Extract the archive and rename its single `cmdline-tools` directory to `latest`. |
| cmdline-tools build 11076708 | Old cmdline-tools 12.0; current stable is 24.0 | Pin commandline-tools 24.0 / build 17093898. |
| `"flutter.sdkPath"` and `"dart.sdkPath"` settings | `flutter.sdkPath` is not a Dart Code setting; paths were absolute handoff examples | Use `dart.flutterSdkPath` with FVM's `.fvm/flutter_sdk` symlink. |
| `.wslconfig` context with `memory=8GB`, `processors=4` | Current WSL already provides 31 GiB / 16 CPUs; capping would hurt Gradle/emulator | Stage only `nestedVirtualization=true`; caps optional and require approval. |
| Session-log cap 20 | Approver chose 50 | All agent MEMORY files enforce 50 entries, FIFO. |
| Repo named `zen-monkey-health` | Workspace origin is `lyndon-bot/chakra` | Use existing repository; product remains Zen Monkey. |
| `~/Android` PATH and `~/.bashrc` | Non-interactive worker shells may not source it | Add exports to `~/.bashrc`; Router verifies/export-equips each worker shell. |
| P0.7 `flutter create smoke_test` | No project config for FVM/no explicit JDK | Use `fvm spawn 3.41.9 create`, then `fvm use 3.41.9`. |
| Raw `Workout.pdf` in project | Contains personal health data | Keep raw copy local/gitignored; only aggregate extract in docs. |
| P0.2 sudo install required | Harness shell has no interactive password | Approver ran the apt/adduser block, then HOST-1; Planner staged `.wslconfig` via `/mnt/c` |
| JDK 17 apt path | Sudo unavailable for P0.3 | Installed user-local Temurin 17.0.21.1+2; `JAVA_HOME` persisted in `.bashrc` |
| Flutter 3.41.9 license parsing | cmdline-tools 24.0.0's new Android CLI `sdkmanager --licenses` exits silently; Flutter expects the legacy summary | Local wrapper preserves `sdkmanager.android-cli` and delegates only `--licenses` to the bundled legacy `SdkManagerCli`; licenses 8/8 accepted; doctor clean (B-004) |

---

## 7. Sources verified 2026-12-29

- Flutter release manifest and pinned archive checksum:
  <https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json>
- Flutter 3.41.9 template defaults (compileSdk 36, targetSdk 36, minSdk 24, AGP 8.11.1, Gradle 8.14, KGP 2.2.20):
  <https://github.com/flutter/flutter/blob/3.41.9/packages/flutter_tools/lib/src/android/gradle_utils.dart>
- Flutter 3.41 release notes:
  <https://docs.flutter.dev/release/release-notes/release-notes-3.41.0>
- Android Gradle Plugin 8.11 compatibility (build-tools 35.0.0, JDK 17):
  <https://developer.android.com/build/releases/agp-8-11-0-release-notes>
- FVM installation (versioned installer) and VS Code configuration:
  <https://fvm.app/documentation/getting-started/installation>,
  <https://fvm.app/documentation/guides/vscode>
- Android SDK package versions/channels:
  <https://dl.google.com/android/repository/repository2-3.xml>,
  <https://dl.google.com/android/repository/sys-img/google_apis/sys-img2-3.xml>
