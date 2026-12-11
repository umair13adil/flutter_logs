//
//  LogStore.swift
//
//  Writes log lines to their files and deletes old logs and exported zips,
//  following the retention settings passed to initLogs.
//

import Foundation

final class LogStore {

    static let shared = LogStore()

    /// Mirrors the retention options of FlutterLogs.initLogs (same defaults as Dart).
    struct Retention {
        var autoClearLogs = true
        var logsRetentionPeriodInDays = 14
        var zipsRetentionPeriodInDays = 3
    }

    /// Zips created by exportLogs / exportFilteredLogs in the Documents directory.
    /// Only these are ever deleted, never other files the app keeps there.
    static let exportZipPrefixes = ["logs_", "filtered_logs_"]

    private let queue = DispatchQueue(label: "flutter_logs.LogStore")
    private var retention = Retention()
    /// Day of the last write, so retention also runs when the day changes while the app is open
    private var lastWriteDay: String?

    private static let dayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let monthFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM"
        return formatter
    }()

    /// Main log file for a day: Log-yyyy-MM-dd.txt (one file per day, like Android).
    static func dailyLogFileName(for date: Date) -> String {
        return "Log-\(dayFormatter.string(from: date)).txt"
    }

    /// File written by logToFile; unchanged from earlier versions: <name>-yyyy-MM.txt
    static func namedLogFileName(_ name: String, for date: Date) -> String {
        return "\(name)-\(monthFormatter.string(from: date)).txt"
    }

    func configure(_ retention: Retention) {
        queue.async {
            self.retention = retention
            self.deleteExpiredFiles(now: Date())
        }
    }

    /// Prints the line to the console and appends it to `fileName` in the logs directory.
    /// Writes happen in order on a serial queue and finish before this returns.
    func write(_ line: String, toFile fileName: String, now: Date = Date()) {
        Swift.print(line)
        queue.sync {
            guard let dir = Logging.defaultLogsDirectoryURL() else {
                Swift.print("{LogStore} {write} {Logs directory not found}")
                return
            }
            let day = LogStore.dayFormatter.string(from: now)
            if lastWriteDay != day {
                // First write of the session or a new day: clear out expired files first
                if lastWriteDay != nil {
                    deleteExpiredFiles(now: now)
                }
                lastWriteDay = day
            }
            append(line + "\n", to: dir.appendingPathComponent(fileName))
        }
    }

    private func append(_ text: String, to fileURL: URL) {
        guard let data = text.data(using: .utf8) else {
            return
        }
        let fm = FileManager.default
        if !fm.fileExists(atPath: fileURL.path) {
            fm.createFile(atPath: fileURL.path, contents: data, attributes: nil)
            return
        }
        guard let handle = try? FileHandle(forWritingTo: fileURL) else {
            Swift.print("{LogStore} {write} {Unable to open \(fileURL.lastPathComponent)}")
            return
        }
        defer { handle.closeFile() }
        handle.seekToEndOfFile()
        handle.write(data)
    }

    // MARK: Retention

    /// Deletes log files not written to for `logsRetentionPeriodInDays` days and export zips
    /// older than `zipsRetentionPeriodInDays` days. Does nothing when autoClearLogs is off;
    /// a period of 0 or less keeps those files.
    private func deleteExpiredFiles(now: Date) {
        guard retention.autoClearLogs else {
            return
        }
        if retention.logsRetentionPeriodInDays > 0, let logsDir = Logging.defaultLogsDirectoryURL() {
            let cutoff = now.addingTimeInterval(-Double(retention.logsRetentionPeriodInDays) * 86_400)
            deleteFiles(in: logsDir, modifiedBefore: cutoff) { _ in true }
        }
        if retention.zipsRetentionPeriodInDays > 0,
           let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let cutoff = now.addingTimeInterval(-Double(retention.zipsRetentionPeriodInDays) * 86_400)
            deleteFiles(in: documents, modifiedBefore: cutoff) { url in
                url.pathExtension == "zip"
                    && LogStore.exportZipPrefixes.contains { url.lastPathComponent.hasPrefix($0) }
            }
        }
    }

    private func deleteFiles(in directory: URL, modifiedBefore cutoff: Date, where include: (URL) -> Bool) {
        let fm = FileManager.default
        guard let urls = try? fm.contentsOfDirectory(at: directory,
                                                     includingPropertiesForKeys: [.contentModificationDateKey, .isRegularFileKey],
                                                     options: .skipsHiddenFiles) else {
            return
        }
        for url in urls where include(url) {
            guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .isRegularFileKey]),
                  values.isRegularFile == true,
                  let modified = values.contentModificationDate,
                  modified < cutoff else {
                continue
            }
            do {
                try fm.removeItem(at: url)
                Swift.print("{LogStore} {retention} {Deleted \(url.lastPathComponent)}")
            } catch {
                Swift.print("{LogStore} {retention} {Unable to delete \(url.lastPathComponent): \(error.localizedDescription)}")
            }
        }
    }
}
