## Unreleased
* iOS: logs are now written to one file per day (`Log-yyyy-MM-dd.txt`) instead of one per month, like Android (#52). A new file starts at midnight even while the app is running. Existing monthly files are still exported and filtered
* iOS: `initLogs` now applies `autoClearLogs`, `logsRetentionPeriodInDays` and `zipsRetentionPeriodInDays`, which iOS ignored before, so logs grew forever. With the defaults (`autoClearLogs: true`, 14 days, 3 days), log files not written to for 14 days and exported zips older than 3 days are deleted at `initLogs` and when the day changes. Only zips created by `exportLogs` / `exportFilteredLogs` (`logs_*.zip`, `filtered_logs_*.zip`) are deleted. Set `autoClearLogs: false` to keep everything
* iOS: fixed `logToFile` and `logThis` writing into each other's files. The first file used in a session received every later log line, so `logToFile` output went into the main log (or the reverse), and a new month never started a new file until the app restarted

## 2.3.0-dev.3
* iOS: added Swift Package Manager support (#84). The plugin now builds with SwiftPM (Flutter's default since 3.44) and still works with CocoaPods. The Swift sources moved to `ios/flutter_logs/Sources/flutter_logs/`, and ZIPFoundation (0.9.19 or newer) comes from SwiftPM or CocoaPods. Apps don't need to change anything
* iOS: removed the Objective-C `FlutterLogsPlugin` wrapper, which SwiftPM can't mix with Swift. The iOS plugin class is now `SwiftFlutterLogsPlugin`; Flutter's generated plugin registration picks this up automatically
* iOS: added a privacy manifest (`PrivacyInfo.xcprivacy`, #65). It declares that the plugin reads file timestamps of its own log files (`NSPrivacyAccessedAPICategoryFileTimestamp`, reason `C617.1`) and collects no data and does no tracking. It is bundled with both SwiftPM and CocoaPods
* iOS: podspec summary and homepage now describe flutter_logs instead of the template text

## 2.3.0-dev.2
* Example and README: the API-key redaction rule never matched keys containing `_` (such as `sk_live_…`). It now uses `(?<=api_key[=:])[A-Za-z0-9_]{20,}`, so only the key is masked. The README's mask-type table now shows what each mask type really outputs
* Android: updated RxLogs to v1.0.28. It now ships its own R8/ProGuard keep rules, so release builds no longer rename or strip the classes it needs (saved configuration, ELK JSON field names, `@Sensitive` redaction). It also fixes loading a saved configuration when encryption is enabled, data-log export zip names that grew with every export, and stops pulling `kotlin-test` into apps
* iOS: `exportFilteredLogs` and `printFilteredLogs` are now supported (#85). Lines are filtered by `keywords` with `filterType` (AND/OR) and `ignoreCase`, and `exportType` limits them to a time range (`WEEKS` = last 7 days). A message that spans several lines keeps its first line's timestamp. The filtered zip is saved in Documents and reported through `logsExported`. `decryptBeforeExporting` has no effect, because iOS logs are not encrypted
* iOS: `logThis` now writes the exception or stack trace to the log file; it was dropped before
* iOS: log timestamps always use the `en_US_POSIX` locale, so they can be read back for time filtering (digits were locale-dependent before)
* iOS: the podspec's minimum iOS version is now 13.0 (it said 9.0, but ZIPFoundation already required 12.0)
* Example: iOS project updated to the current Flutter template and an iOS 15.0 deployment target, which Xcode 27 requires
* Fixed `logThis` with an `exception`: the log message ended in `Error: null` because it used `error` instead of `exception`
* Fixed three `dart analyze` warnings in `lib/flutter_logs.dart` (no behaviour change)

## 2.3.0-dev.1
* **Breaking:** the minimum supported versions are now Flutter 3.44 and Dart 3.12. Apps on older Flutter versions stay on 2.2.8
* Android: builds with Android Gradle Plugin 9 and built-in Kotlin (`android.builtInKotlin=true`), and still builds with AGP 8. Following Flutter's built-in Kotlin migration guide, the plugin no longer applies `kotlin-android` itself; AGP 9 provides Kotlin, and Flutter 3.44+ applies the Kotlin Gradle plugin when built-in Kotlin is off. This also removes Flutter's "plugins that apply Kotlin Gradle Plugin" warning
* Android: replaced `android.kotlinOptions` (not available with built-in Kotlin) with a top-level `kotlin { compilerOptions { jvmTarget = JVM_1_8 } }` block, so Kotlin still targets Java 8 to match `compileOptions`
* Android: bumped the plugin's Kotlin Gradle plugin version from 1.8.10 to 2.2.20 and removed the explicit `kotlin-stdlib-jdk7` dependency; the standard library is added automatically
* Android: added a consumer keep rule for WorkManager's Room database constructor. Under AGP 9's R8 strict full mode, the rule shipped with Room 2.5 no longer keeps it, so release builds crashed at startup
* Flutter 3.44 is required because the plugin now relies on Flutter to apply Kotlin when built-in Kotlin is off
* Example: now depends on the plugin by path instead of from pub.dev, and uses Kotlin 2.2.20 (the minimum for Flutter 3.47) with a larger Gradle heap

## 2.2.8
* Fixed exporting logs a second time in the example app — it used a single static `Completer`, so later exports immediately returned the first export's (possibly deleted) zip path and the `logsExported` handler threw `Bad state: Future already completed`. A new `Completer` is now created for each export
* Fixed `type 'Null' is not a subtype of type 'String'` errors — every Dart method except `initLogs` now treats the native reply as nullable (`String?`)
* Android: `logThis`, `logToFile`, `printLogs`, `printFileLogForName`, `printFilteredLogs` and `clearLogs` now reply to the method call, so awaiting them no longer hangs
* iOS: methods not yet implemented on iOS (`initMQTT`, `setMetaInfo`, `exportFileLogForName`, `exportAllFileLogs`, `printFileLogForName`, `exportFilteredLogs`, `printFilteredLogs`) now reply with a "Not supported on iOS" message instead of never replying; unknown methods return `FlutterMethodNotImplemented`
* iOS: `logThis` and `logToFile` now reply when arguments are missing or the logs directory is not found; `clearLogs` and `printLogs` no longer reply more than once
* iOS: export failures now send `logsExported` with the error message, matching Android, so listeners waiting for an export are always notified

## 2.2.7
* Refactored `FlutterLogsPlugin` to modern Flutter plugin standards — all state (`channel`, `eventChannel`, `applicationContext`) moved from static `companion object` fields to instance fields, eliminating potential memory leaks when the engine is detached and re-attached
* Removed `@JvmStatic` annotations; `setUpPluginMethods` and `invokeChannelMethod` are now private instance methods, consistent with the `FlutterPlugin` embedding API contract
* Channels are explicitly nulled out in `onDetachedFromEngine` to prevent stale reference retention
* Removed unused imports (`Activity`, `PluginRegistry`)
* Simplified example `MainActivity` — removed redundant `onCreate` override; `FlutterActivity` handles initialization automatically

## 2.2.6
* Wrapped all Native→Dart `invokeMethod` calls in `Handler(Looper.getMainLooper()).post { }` inside the shared `invokeChannelMethod` helper — guarantees main-thread dispatch regardless of the thread the RxJava subscription delivers on, preventing potential `IllegalStateException` crashes on devices where the observable completes off the main thread

## 2.2.5
* Added `MethodChannel.Result` callback to all Native→Dart `invokeMethod` calls (`logsExported`, `logsPrinted`) via a shared `invokeChannelMethod` helper — delivery outcome (success, Dart-side error, or missing handler) is now logged to Logcat under the `FlutterLogsPlugin` tag, making it straightforward to diagnose cases where `setMethodCallHandler` was not registered before export was triggered

## 2.2.4
* Fixed runtime type error (`type 'Null' is not a subtype of type 'String'`) in `exportLogs` — `invokeMethod` return type is now correctly declared as nullable (`String?`) with a safe fallback, preventing crashes when the native side returns null

## 2.2.3
* Fixed missing `result.success()` reply in `exportLogs`, `exportFileLogForName`, `exportAllFileLogs`, and `exportFilteredLogs` handlers — the omission caused the Dart-side channel call to hang indefinitely, which could silently suppress the `logsExported` callback from ever reaching the client app
* Added diagnostic logging when the method channel is unexpectedly null during a log export

## 2.2.2
* Added Backpressure support for high-volume logging scenarios
* Added Redaction & Masking support for sensitive data (Email, Phone, Credit Card, JWT, IP, custom patterns)
* Added Search & Filter functionality for logs (exportFilteredLogs, printFilteredLogs)
* Added multiple MaskTypes: FULL_MASK, PARTIAL, HASH
* Added custom RedactionRule support with regex patterns
* Updated example app with comprehensive demos for all new features

## 2.2.1
* Updated sourceCompatibility & targetCompatibility to JavaVersion.VERSION_1_8

## 2.2.0
* Updated RxLogs version
* Added support for 'isEnabled' flag to disable logs writing completely

## 2.1.10
* Set min sdkVersion to 16

## 2.1.9
* Added support for Android SDK 33

## 2.1.8
* Fixed build issues from [PR #47]

## 2.1.7
* Added Support for Android Embedding v2
* Updated dependencies
* Fixes PR #28,async functions should return Future + format

## 2.1.6
* Added support for flutter 3 build

## 2.1.5
* Removed double logs printing
* Updated RxLogs versions

## 2.1.4
* Null Safety Added

## 2.1.3
* Fixed file write issue on iOS Release Builds

## 2.1.2
* Added support for logging in iOS apps

## 2.1.1

* Improved logs export flow
* Added example for exporting logs in example app

## 2.1.0

* Updated Error messages Format in case of Errors & Exception logs

## 2.0.6

* Updated PLogs library version
* Removed Runtime permissions for storage

## 0.0.1

* TODO: Describe initial release.
