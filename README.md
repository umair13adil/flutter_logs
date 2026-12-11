![flutter_logs: file-based logging for Flutter apps on Android and iOS, with real-time streaming to the ELK Stack](pictures/banner.png)

# flutter_logs

**A file-based, advanced logging framework for Flutter apps on Android and iOS.**

[![pub package](https://img.shields.io/pub/v/flutter_logs)](https://pub.dev/packages/flutter_logs)
[![pub likes](https://img.shields.io/pub/likes/flutter_logs)](https://pub.dev/packages/flutter_logs/score)
[![pub points](https://img.shields.io/pub/points/flutter_logs)](https://pub.dev/packages/flutter_logs/score)
[![platforms](https://img.shields.io/badge/platform-android%20%7C%20ios-blue)](#features)
[![license](https://img.shields.io/badge/license-Apache%202.0-green)](LICENSE)

flutter_logs writes your app's logs to files on the device, so you can read, filter and export them later, even when the device was offline. Logs are organized into folders and files by time, can be zipped and shared, and can hide sensitive data before it is written. On Android you can also stream logs in real time over MQTT to an [ELK Stack](https://www.elastic.co/what-is/elk-stack) (Elasticsearch, Logstash, Kibana) and explore them on a Kibana dashboard.

> **Read the guide on Medium:** [Sending logs from Flutter apps in real-time using ELK stack & MQTT](https://itnext.io/sending-logs-from-flutter-apps-in-real-time-using-elk-stack-mqtt-c24fa0cb9802)
> walks through setting up flutter_logs, Logstash, MQTT and Kibana end to end.

## Contents

- [Features](#features)
- [Installation](#installation)
- [Quick start](#quick-start)
- [Configuration](#configuration)
- [Logging](#logging)
- [Where are my logs stored?](#where-are-my-logs-stored)
- [Exporting and printing logs](#exporting-and-printing-logs)
- [Search and filter](#search-and-filter)
- [Redaction and masking (PII protection)](#redaction-and-masking-pii-protection)
- [Backpressure](#backpressure)
- [ELK Stack schema](#elk-stack-schema)
- [Streaming logs over MQTT](#streaming-logs-over-mqtt)
- [Example app](#example-app)
- [Native libraries](#native-libraries)
- [Author and support](#author-and-support)

## Features

| Feature | Android | iOS |
|---|:---:|:---:|
| Log to files | ✅ a new file every hour | ✅ one file per month |
| Log levels: `INFO`, `WARNING`, `ERROR`, `SEVERE` | ✅ | ✅ |
| Custom log files for specific events (`logToFile`) | ✅ | ✅ |
| Log exceptions and errors with stack traces | ✅ | ✅ |
| Export logs as a zip, or print them as a string | ✅ | ✅ |
| Search and filter logs by keywords | ✅ | ✅ |
| Clear logs | ✅ | ✅ |
| Export or print a custom log file by name | ✅ | — |
| Export by time period (today, last hour, last 24 hours, week) | ✅ | Filtered export only |
| Log formats: curly, square, CSV or custom | ✅ | — |
| Custom timestamps and directory structures | ✅ | — |
| Encrypted log files | ✅ | — |
| Redaction and masking of sensitive data (PII) | ✅ | — |
| Backpressure for high-volume logging | ✅ | — |
| ELK Stack (Logstash) JSON schema | ✅ | — |
| Real-time streaming over MQTT (SSL) | ✅ | — |
| Swift Package Manager and CocoaPods | | ✅ |

## Installation

Add the package:

```sh
flutter pub add flutter_logs
```

Then import it:

```dart
import 'package:flutter_logs/flutter_logs.dart';
```

**Requirements**

- **Android:** API 16 or later.
- **iOS:** iOS 13 or later. The plugin supports both Swift Package Manager and CocoaPods and ships an Apple privacy manifest. Nothing else to set up.
- **Flutter:** the 2.3.0 pre-releases need Flutter 3.44 or later (Dart 3.12 or later).

## Quick start

```dart
import 'package:flutter/material.dart';
import 'package:flutter_logs/flutter_logs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Set up logging once, before runApp.
  await FlutterLogs.initLogs(
    directoryStructure: DirectoryStructure.FOR_DATE,
    timeStampFormat: TimeStampFormat.TIME_FORMAT_READABLE,
    logFileExtension: LogFileExtension.LOG,
    logLevelsEnabled: [LogLevel.INFO, LogLevel.WARNING, LogLevel.ERROR, LogLevel.SEVERE],
    logsWriteDirectoryName: "MyLogs",
    logsExportDirectoryName: "MyLogs/Exported",
  );

  runApp(MyApp());
}

// 2. Log from anywhere.
FlutterLogs.logInfo("MyApp", "startup", "App started");

// 3. Export everything as a zip when you need it.
FlutterLogs.exportLogs(exportType: ExportType.ALL);
```

## Configuration

Call `FlutterLogs.initLogs` before `runApp`. Three parameters are required; everything else has a default.

```dart
await FlutterLogs.initLogs(
  // Required
  directoryStructure: DirectoryStructure.FOR_DATE,
  timeStampFormat: TimeStampFormat.TIME_FORMAT_READABLE,
  logFileExtension: LogFileExtension.LOG,

  // Commonly set
  logLevelsEnabled: [LogLevel.INFO, LogLevel.WARNING, LogLevel.ERROR, LogLevel.SEVERE],
  logTypesEnabled: ["device", "network", "errors"],
  logsWriteDirectoryName: "MyLogs",
  logsExportDirectoryName: "MyLogs/Exported",
  logsRetentionPeriodInDays: 14,
  isDebuggable: true,
);
```

<details>
<summary><b>All <code>initLogs</code> parameters</b></summary>

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| `directoryStructure` | `DirectoryStructure` | **required** | How log files are arranged on disk. See values below. |
| `timeStampFormat` | `TimeStampFormat` | **required** | Timestamp format appended to each log entry. See values below. |
| `logFileExtension` | `LogFileExtension` | **required** | File extension for log files. See values below. |
| `logLevelsEnabled` | `List<LogLevel>?` | `null` (all) | Which log levels are written to file. Omit to enable all levels. |
| `logTypesEnabled` | `List<String>?` | `null` | Names of custom log-type files (used with `logToFile`). |
| `logsRetentionPeriodInDays` | `int` | `14` | Log files older than this are deleted automatically. |
| `zipsRetentionPeriodInDays` | `int` | `3` | Exported zip files older than this are deleted automatically. |
| `autoDeleteZipOnExport` | `bool` | `false` | Delete the zip file from the export directory after a successful export. |
| `autoClearLogs` | `bool` | `true` | Automatically clear log files when retention period expires. |
| `autoExportErrors` | `bool` | `true` | Automatically export `ERROR`/`SEVERE` logs when they occur. |
| `encryptionEnabled` | `bool` | `false` | Encrypt log files on disk. Requires `encryptionKey`. |
| `encryptionKey` | `String` | `""` | AES encryption key. Only used when `encryptionEnabled` is `true`. |
| `logSystemCrashes` | `bool` | `true` | Capture uncaught exceptions and log them automatically. |
| `isDebuggable` | `bool` | `true` | Print internal plugin debug messages to the console. |
| `debugFileOperations` | `bool` | `true` | Log file read/write operations to the console for tracing. |
| `attachTimeStamp` | `bool` | `true` | Prepend a timestamp to each log entry. |
| `attachNoOfFiles` | `bool` | `true` | Append the current file count to each log entry. |
| `zipFilesOnly` | `bool` | `false` | Export logs as a zip even when a single file would suffice. |
| `logsWriteDirectoryName` | `String` | `""` | Subdirectory name inside app storage where logs are written. |
| `logsExportZipFileName` | `String` | `""` | Custom name for the exported zip file (without extension). |
| `logsExportDirectoryName` | `String` | `""` | Subdirectory inside app storage where exported zips are placed. |
| `singleLogFileSize` | `int` | `2` | Maximum size of a single log file in MB before a new one is created. |
| `enabled` | `bool` | `true` | Master switch: set to `false` to disable all logging without changing config. |
| `forceWriteLogs` | `bool` | `true` | Write logs immediately even when the internal buffer is not full. |
| `enableLogsWriteToFile` | `bool` | `true` | Write log entries to files. Disable to log to console only. |
| `formatType` | `FormatType` | `FORMAT_CURLY` | Structure of each log entry. See values below. |
| `customFormatOpen` | `String` | `" "` | Opening delimiter used when `formatType` is `FORMAT_CUSTOM`. |
| `customFormatClose` | `String` | `" "` | Closing delimiter used when `formatType` is `FORMAT_CUSTOM`. |
| `logFilesLimit` | `int` | `100` | Maximum number of log files kept on disk before the oldest are removed. |
| `nameForEventDirectory` | `String` | `""` | Directory name for event logs. Used when `directoryStructure` is `FOR_EVENT`. |
| `autoExportLogTypes` | `List<String>?` | `null` | Log-type names that are exported automatically on a timer. |
| `autoExportLogTypesPeriod` | `int` | `0` | Interval in minutes between automatic exports. `0` disables the timer. |
| `csvDelimiter` | `String` | `""` | Column separator used when `formatType` is `FORMAT_CSV`. |
| `exportFormatted` | `bool` | `true` | Apply formatting rules when exporting (pretty-print). |
| `exportFileNamePreFix` | `String` | `""` | String prepended to the exported zip file name. |
| `exportFileNamePostFix` | `String` | `""` | String appended to the exported zip file name. |
| `backpressureConfig` | `BackpressureConfig?` | `null` | Queue and per-level quota settings for high-volume logging. See [Backpressure](#backpressure). |
| `redactionConfig` | `RedactionConfig?` | `null` | PII masking rules applied before writing each log entry. See [Redaction](#redaction-and-masking-pii-protection). |

</details>

<details>
<summary><b>Enum values</b></summary>

**`DirectoryStructure`**

| Value | Description |
|-------|-------------|
| `FOR_DATE` | One directory per date, one file per hour inside it. |
| `FOR_EVENT` | All logs grouped into a single named event directory (`nameForEventDirectory`). |
| `SINGLE_FILE_FOR_DAY` | One log file per day. |

**`TimeStampFormat`**

| Value | Example output |
|-------|---------------|
| `DATE_FORMAT_1` | `2024-01-15` |
| `DATE_FORMAT_2` | `15-01-2024` |
| `TIME_FORMAT_FULL_JOINED` | `150120241030` |
| `TIME_FORMAT_FULL_1` | `15-01-2024 10:30:00` |
| `TIME_FORMAT_FULL_2` | `15/01/2024 10:30:00` |
| `TIME_FORMAT_24_FULL` | `2024-01-15 10:30:00` |
| `TIME_FORMAT_READABLE` | `15 January 2024 10:30 AM` |
| `TIME_FORMAT_READABLE_2` | `Jan 15, 2024 10:30 AM` |
| `TIME_FORMAT_SIMPLE` | `10:30:00` |

**`LogFileExtension`**

| Value | Extension |
|-------|-----------|
| `LOG` | `.log` |
| `TXT` | `.txt` |
| `CSV` | `.csv` |
| `NONE` | *(no extension)* |

**`LogLevel`**

| Value | Use for |
|-------|---------|
| `INFO` | General informational events |
| `WARNING` | Potentially harmful situations |
| `ERROR` | Error events that allow the app to continue |
| `SEVERE` | Critical failures |

**`FormatType`**

| Value | Entry format |
|-------|-------------|
| `FORMAT_CURLY` | `{tag} {message} {timestamp}` |
| `FORMAT_SQUARE` | `[tag] [message] [timestamp]` |
| `FORMAT_CSV` | Comma-separated (or `csvDelimiter`) columns |
| `FORMAT_CUSTOM` | Uses `customFormatOpen` / `customFormatClose` as delimiters |

**`ExportType`** *(used in export calls, not `initLogs`)*

| Value | Exports logs from |
|-------|------------------|
| `TODAY` | The current day |
| `LAST_HOUR` | The last 60 minutes |
| `LAST_24_HOURS` | The last 24 hours |
| `WEEKS` | The last 7 days |
| `ALL` | All retained log files |

</details>

## Logging

There are two ways to log: **hourly logs**, which the plugin organizes for you, and **custom file logs** for specific events.

### Hourly logs

On Android, each log call is written to a file named after the current hour on the device (24-hour format), for example `0110202013.log`, and all logs for one date go into the same directory. On iOS, logs are written to one file per month, for example `Log-2026-12.txt`.

```dart
FlutterLogs.logThis(
  tag: 'MyApp',
  subTag: 'logData',
  logMessage: 'This is a log message: ${DateTime.now().millisecondsSinceEpoch}',
  level: LogLevel.INFO,
);
```

Or use the shorthand methods:

```dart
FlutterLogs.logInfo("TAG", "subTag", "My log message");
FlutterLogs.logWarn("TAG", "subTag", "My log message");
FlutterLogs.logError("TAG", "subTag", "My log message");
FlutterLogs.logErrorTrace("TAG", "subTag", "My log message", Error());
```

### Custom file logs

To keep the logs for a particular event in their own file, for example locations or API calls:

**1. Declare the file names in `initLogs`.** The logger uses these names to find the files, so nothing is logged for a name that isn't listed.

```dart
await FlutterLogs.initLogs(
  // ...
  logTypesEnabled: ["Locations", "Jobs", "API"],
);
```

**2. Log to a file by name.** Choose whether to append to the file or overwrite it.

```dart
FlutterLogs.logToFile(
  logFileName: "Locations",
  overwrite: false,
  logMessage: "{0.0,0.0}",
);
```

### Exceptions and errors

Pass a caught exception or error and it is written to the log along with the message:

```dart
try {
  var i = 100 ~/ 0;
  print("$i");
} catch (e) {
  FlutterLogs.logThis(
    tag: 'MyApp',
    subTag: 'Caught an exception.',
    logMessage: 'Caught an exception!',
    exception: e is Exception ? e : Exception(e.toString()),
    level: LogLevel.ERROR,
  );
}
```

```dart
try {
  dynamic i;
  print(i * 10);
} catch (e) {
  FlutterLogs.logThis(
    tag: 'MyApp',
    subTag: 'Caught an error.',
    logMessage: 'Caught an error!',
    error: e is Error ? e : null,
    level: LogLevel.ERROR,
  );
}
```

### Clear logs

```dart
FlutterLogs.clearLogs();
```

## Where are my logs stored?

Logs are saved in your app's own storage directory.

| Android | iOS |
|---|---|
| `Android/data/[YOUR_APP_PACKAGE]/files/[YOUR_LOGS_FOLDER_NAME]/Logs/` | `[YOUR_APP_CONTAINER]/AppData/Library/Application Support/Logs/` |
| ![Logs folder on Android](pictures/picture2.png) | ![Logs folder on iOS](pictures/picture3.png) |

## Exporting and printing logs

Exported zip files are saved in the directory set by `logsExportDirectoryName`:

```dart
await FlutterLogs.initLogs(
  // ...
  logsExportDirectoryName: "MyLogs/Exported",
);
```

Export all logs as a zip, or print them as a string:

```dart
FlutterLogs.exportLogs(exportType: ExportType.ALL);
FlutterLogs.printLogs(exportType: ExportType.ALL);
```

Export or print a custom log file (Android):

```dart
FlutterLogs.exportFileLogForName(logFileName: "Locations");
FlutterLogs.printFileLogForName(logFileName: "Locations");
```

### Getting the results

Exports and prints run in the background. Listen on the plugin's channel to get the zip file name (`logsExported`) or the printed text (`logsPrinted`):

```dart
import 'dart:io';
import 'package:flutter_logs/flutter_logs.dart';
import 'package:path_provider/path_provider.dart';

FlutterLogs.channel.setMethodCallHandler((call) async {
  if (call.method == 'logsExported') {
    final zipName = call.arguments.toString();

    final Directory? directory = Platform.isIOS
        ? await getApplicationDocumentsDirectory()
        : await getExternalStorageDirectory();

    final file = File("${directory!.path}/$zipName");
    if (file.existsSync()) {
      FlutterLogs.logInfo(TAG, "export", "Logs ready to share: ${file.path}");
    } else {
      FlutterLogs.logError(TAG, "export", "File not found in storage.");
    }
  } else if (call.method == 'logsPrinted') {
    // call.arguments holds the printed logs.
  }
});
```

<details>
<summary><b>Zipping the logs folder yourself</b></summary>

If you'd rather build the zip in Dart, add [`flutter_archive`](https://pub.dev/packages/flutter_archive):

```yaml
dependencies:
  flutter_archive: ^6.0.3
```

```dart
final Directory? directory = Platform.isIOS
    ? await getApplicationDocumentsDirectory()
    : await getExternalStorageDirectory();

final logsDir = Directory("${directory!.path}/$_logsDirectory");
final zipFile = File("${directory.path}/logs.zip");

try {
  await ZipFile.createFromDirectory(
    sourceDir: logsDir,
    zipFile: zipFile,
    includeBaseDirectory: true,
  );
} catch (e) {
  print(e);
}
```

</details>

## Search and filter

Search all log files for keywords and export or print only the lines that match.

```dart
// Export lines that contain ANY of the keywords
FlutterLogs.exportFilteredLogs(
  keywords: ['ERROR', 'login', 'failed'],
  filterType: FilterType.OR,
  exportType: ExportType.ALL,
  ignoreCase: true,
);

// Print lines from today that contain ALL of the keywords
FlutterLogs.printFilteredLogs(
  keywords: ['network', 'timeout'],
  filterType: FilterType.AND,
  exportType: ExportType.TODAY,
  ignoreCase: true,
);
```

| FilterType | Matches lines containing |
|------------|-------------|
| `FilterType.OR` | **any** of the keywords |
| `FilterType.AND` | **all** of the keywords |

**On iOS:** `exportType` keeps only entries logged in that period (`TODAY`, `LAST_HOUR`, `LAST_24_HOURS`, `WEEKS` = last 7 days, or `ALL`). `decryptBeforeExporting` has no effect because iOS logs are not encrypted. The filtered zip is saved in the app's Documents directory, and its file name is sent to `logsExported`, as with `exportLogs`.

## Redaction and masking (PII protection)

*Android only.* Mask sensitive data such as emails, phone numbers and card numbers before it is written to a log, to protect user privacy and help with compliance.

### Built-in patterns

```dart
await FlutterLogs.initLogs(
  // ...
  redactionConfig: RedactionConfig(
    enableBuiltInPatterns: {
      BuiltInPattern.EMAIL,
      BuiltInPattern.PHONE_NUMBER,
      BuiltInPattern.CREDIT_CARD,
      BuiltInPattern.JWT_TOKEN,
      BuiltInPattern.IP_ADDRESS,
    },
    defaultMaskType: MaskType.FULL_MASK,
  ),
);
```

### Custom rules

Define your own rules with regular expressions:

```dart
await FlutterLogs.initLogs(
  // ...
  redactionConfig: RedactionConfig(
    enableBuiltInPatterns: {BuiltInPattern.EMAIL},
    customRules: [
      // Mask SSN patterns (XXX-XX-XXXX)
      RedactionRule(
        name: 'SSN',
        patternString: r'\b\d{3}-\d{2}-\d{4}\b',
        maskType: MaskType.FULL_MASK,
      ),
      // Partially mask API keys (keeps the first and last 2 characters)
      RedactionRule(
        name: 'API_KEY',
        patternString: r'(?<=api_key[=:])[A-Za-z0-9_]{20,}',
        maskType: MaskType.PARTIAL,
      ),
      // Hash user IDs, so you can still track them without exposing them
      RedactionRule(
        name: 'USER_ID',
        patternString: r'user_id[=:]\s*(\d+)',
        maskType: MaskType.HASH,
      ),
      // Custom replacement text
      RedactionRule(
        name: 'PASSWORD',
        patternString: r'password[=:]\s*\S+',
        maskType: MaskType.FULL_MASK,
        replacement: 'password=[REDACTED]',
      ),
    ],
    defaultMaskType: MaskType.FULL_MASK,
  ),
);
```

### Mask types

| MaskType | What it does | Example |
|----------|-------------|---------|
| `FULL_MASK` | Replaces the whole match | `john@email.com` → `***` |
| `PARTIAL` | Keeps the first and last 2 characters (values of 6 characters or fewer keep 1 each; 3 or fewer are fully masked) | `sk_live_abc123xyz789secret` → `sk********et` |
| `HASH` | Replaces the match with the first 8 hex characters of its SHA-256 hash | `user_id=12345` → `[sha256:7d9b7b5f]` |

## Backpressure

*Android only.* When an app logs a lot, backpressure limits the queue size and sets a quota per log level, so logging can't exhaust memory and important logs still get through.

```dart
await FlutterLogs.initLogs(
  // ...
  backpressureConfig: BackpressureConfig(
    queueCapacity: 500,        // Max logs in the queue before dropping
    warnQueueCapacity: 400,    // Warn when the queue reaches this size
    perLevelQuotas: {
      LogLevel.INFO: 100,      // Max 100 INFO logs per window
      LogLevel.WARNING: 50,    // Max 50 WARNING logs per window
      LogLevel.ERROR: 200,     // Leave room for errors
      LogLevel.SEVERE: 200,    // Leave room for severe logs
    },
    quotaWindowMillis: 60000,  // 1-minute quota window
  ),
);
```

## ELK Stack schema

*Android only.* Add meta information to every log so you can filter better in Logstash and Kibana. With this set, logs are written as delimited JSON that follows the ELK schema.

```dart
await FlutterLogs.setMetaInfo(
  appId: "flutter_logs_example",
  appName: "Flutter Logs Demo",
  appVersion: "1.0",
  language: "en-US",
  deviceId: "00012",
  environmentId: "7865",
  environmentName: "dev",
  organizationId: "5767",
  userId: "883023-2832-2323",
  userName: "jane_doe",
  userEmail: "jane@example.com",
  deviceSerial: "YJBKKSNKDNK676",
  deviceBrand: "LG",
  deviceName: "LG-Y08",
  deviceManufacturer: "LG",
  deviceModel: "989892BBN",
  deviceSdkInt: "26",
  latitude: "0.0",
  longitude: "0.0",
  labels: {"env": "dev"},
);
```

<details>
<summary><b>Example log entry</b></summary>

```json
{
  "user": {
    "user.email": "jane@example.com",
    "user.full_name": "jane",
    "user.id": "17282738",
    "user.hash": "1",
    "user.name": "Jane"
  },
  "message": "{OkHttpClient}  {X-XSS-Protection: 1; mode=block} [30 June 2020 04:15:16 PM]",
  "@version": "1",
  "log.logger": "PLogger",
  "host": {
    "host.type": "Android",
    "host.name": "LG",
    "host.architecture": "LG 23",
    "host.hostname": "8000",
    "host.id": "LG",
    "host.ip": "0.0.0.0",
    "host.mac": ""
  },
  "labels": "{}",
  "app": {
    "app.language": "en-US",
    "app.id": "com.example.develop",
    "app.name": "Flutter Dev",
    "app.version": "0.0.108"
  },
  "process.thread.name": "DATA_LOG",
  "organization": {
    "organization.name": "debug",
    "organization.id": "BlackBox"
  },
  "geo": {
    "geo.location": "{ \"lon\": 0.0, \"lat\": 0.0 }"
  },
  "service.name": "Network",
  "@timestamp": "2020-06-30T16:27:36.894Z",
  "topic": "com.flutter.elk.logs",
  "log.level": "INFO"
}
```

</details>

## Streaming logs over MQTT

*Android only.* Send every log to an MQTT broker in real time; Logstash can subscribe to the topic and forward logs to Elasticsearch and Kibana. The [Medium article](https://itnext.io/sending-logs-from-flutter-apps-in-real-time-using-elk-stack-mqtt-c24fa0cb9802) shows the full setup. Connections use SSL.

**1. Add your broker's CA certificate** to your assets directory.

**2. Register it in `pubspec.yaml`:**

```yaml
flutter:
  assets:
    - m2mqtt_ca.crt
```

**3. Start MQTT logging:**

```dart
await FlutterLogs.initMQTT(
  topic: "YOUR_TOPIC",
  brokerUrl: "", // URL without the scheme
  certificate: "m2mqtt_ca.crt",
  port: "8883",
);
```

That's it. If you only want MQTT and don't need logs on the device, turn off local files:

```dart
await FlutterLogs.initMQTT(
  // ...
  writeLogsToLocalStorage: false,
);
```

## Example app

The [example app](example) shows every feature: basic logging, custom files, export, backpressure, redaction and filtering.

<p>
  <img src="pictures/picture4.png" alt="Example app: logging and backpressure" width="260">
  &nbsp;
  <img src="pictures/picture5.png" alt="Example app: more options" width="260">
</p>

## Native libraries

- **Android:** [RxLogs](https://github.com/umair13adil/RxLogs) (see its [wiki](https://github.com/umair13adil/RxLogs/wiki) for details)
- **iOS:** [ZIPFoundation](https://github.com/weichsel/ZIPFoundation)

## Author and support

flutter_logs is developed by Umair Adil. For questions, email <m.umair.adil@gmail.com> or [open an issue](https://github.com/umair13adil/flutter_logs/issues).

Read more: [Sending logs from Flutter apps in real-time using ELK stack & MQTT](https://itnext.io/sending-logs-from-flutter-apps-in-real-time-using-elk-stack-mqtt-c24fa0cb9802) on Medium.

If flutter_logs saves you time, you can buy [Umair Adil](https://twitter.com/umair13adil) a coffee:

[![Buy me a coffee](https://www.buymeacoffee.com/assets/img/guidelines/download-assets-sm-1.svg)](https://www.buymeacoffee.com/umairadil)
