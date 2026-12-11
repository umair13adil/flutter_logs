//
//  LogHelper.swift
//
//  Created by Umair Adil on 10/11/2020.
//

import Flutter
import Foundation
import ZIPFoundation

class LogHelper: NSObject {
    
    static var TAG = "LogHelper"
    
    //MARK: constants
    static let sharedInstance = LogHelper()
    
    static var logFilePath: String {
        return ""
    }
    
    static func initLogs(result: @escaping FlutterResult){
        print("initLogs")
        
    }
    
    static func logToFile(result: @escaping FlutterResult, logFileName:String, message:String,
                          overwrite:Bool, appendTimeStamp:Bool){
        let log = "{\(logFileName)} {\(message)} {\(overwrite)}"
        
        guard let dirURL = Logging.defaultLogsDirectoryURL() else {
            print("Logs directory not found")
            result("{\(TAG)} {logs} {Logs directory not found} {\(getTimeStamp())}")
            return
        }
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "y-MM"
        
        let fileName = "\(logFileName)-\(dateFormatter.string(from: Date()))"
        let fileURL = dirURL.appendingPathComponent(fileName).appendingPathExtension("txt")
        let output = FileOutput(filePath: fileURL.path)
        Logger.sharedInstance.addOutput(output)
        Logger.sharedInstance.log(prefix() + ": " + log)
        result(log)
    }
    
    static func logThis(result: @escaping FlutterResult,
                        tag:String,
                        subTag:String,
                        logMessage:String,
                        level:String){
        let log = "{\(tag)} {\(subTag)} {\(logMessage)} {\(level)}"
        
        guard let dirURL = Logging.defaultLogsDirectoryURL() else {
            print("Logs directory not found")
            result("{\(TAG)} {logs} {Logs directory not found} {\(getTimeStamp())}")
            return
        }
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "y-MM"
        
        let fileName = "Log-\(dateFormatter.string(from: Date()))"
        let fileURL = dirURL.appendingPathComponent(fileName).appendingPathExtension("txt")
        let output = FileOutput(filePath: fileURL.path)
        Logger.sharedInstance.addOutput(output)
        Logger.sharedInstance.log(prefix() + ": " + log)
        result(log)
    }
    
    static func logThis(result: @escaping FlutterResult,
                        tag:String,
                        subTag:String,
                        logMessage:String,
                        level:String,
                        exception:String){
        var log = "{\(tag)} {\(subTag)} {\(logMessage)} {\(level)}"
        if !exception.isEmpty {
            log += " {\(exception)}"
        }
        guard let dirURL = Logging.defaultLogsDirectoryURL() else {
            print("Logs directory not found")
            result("{\(TAG)} {logs} {Logs directory not found} {\(getTimeStamp())}")
            return
        }
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "y-MM"
        
        let fileName = "Log-\(dateFormatter.string(from: Date()))"
        let fileURL = dirURL.appendingPathComponent(fileName).appendingPathExtension("txt")
        let output = FileOutput(filePath: fileURL.path)
        Logger.sharedInstance.addOutput(output)
        Logger.sharedInstance.log(prefix() + ": " + log)
        result(log)
    }
    
    static func getFiles(result: @escaping FlutterResult,eventSink: FlutterEventSink?,channel : FlutterMethodChannel?){
        guard let files = Logging.fileURLs  else {
            exportFailed(result: result, channel: channel, message: "{\(TAG)} {getFiles} {No Files found!} {\(getTimeStamp())}")
            return
        }
        
        if(!files.isEmpty){
            
            files.forEach { (fileURL) in
                print(fileURL.absoluteURL)
            }
            
            zipLogs(result: result, zipName: "logs",eventSink:eventSink, channel:channel)
        }else{
            exportFailed(result: result, channel: channel, message: "{\(TAG)} {getFiles} {No Files found!} {\(getTimeStamp())}")
        }
    }
    
    // Reply to the method call and notify 'logsExported' listeners of the failure, as Android does
    static func exportFailed(result: @escaping FlutterResult, channel : FlutterMethodChannel?, message: String){
        print(message)
        result(message)
        channel?.invokeMethod("logsExported", arguments: message)
    }
    
    static func printLogs(result: @escaping FlutterResult,eventSink: FlutterEventSink?,channel : FlutterMethodChannel?){
        
        guard let files = Logging.fileURLs  else {
            result("{\(TAG)} {printLogs} {No Files found!} {\(getTimeStamp())}")
            return
        }
        
        if(!files.isEmpty){
            
            // A FlutterResult can only be replied to once, so reply after all files are printed
            var unreadFiles = [URL]()
            files.forEach { (fileURL) in
                //reading
                do {
                    let text2 = try String(contentsOf: fileURL, encoding: .utf8)
                    channel?.invokeMethod("logsPrinted", arguments: text2)
                }
                catch {
                    print(error)
                    unreadFiles.append(fileURL)
                }
            }
            
            if(unreadFiles.isEmpty){
                result("{\(TAG)} {printLogs} {Printed \(files.count) file(s)} {\(getTimeStamp())}")
            }else{
                result("{\(TAG)} {printLogs} {Unable to read file(s). \(unreadFiles)} {\(getTimeStamp())}")
            }
        }else{
            result("{\(TAG)} {printLogs} {No Files found!} {\(getTimeStamp())}")
        }
    }
    
    // MARK: Filtered logs

    /// Copies the matching lines of each log file into a temporary folder, zips it into the
    /// Documents directory and reports the zip name through 'logsExported', like exportLogs.
    static func exportFilteredLogs(result: @escaping FlutterResult, filter: LogFilter, channel : FlutterMethodChannel?){
        DispatchQueue.global(qos: .userInitiated).async {
            let outcome = writeFilteredLogs(filter: filter)
            DispatchQueue.main.async {
                switch outcome {
                case .failure(let message):
                    exportFailed(result: result, channel: channel, message: "{\(TAG)} {exportFilteredLogs} {\(message)} {\(getTimeStamp())}")
                case .success(let zipURL):
                    print("{\(TAG)} {exportFilteredLogs} {Zip created: \(zipURL.lastPathComponent)} {\(getTimeStamp())}")
                    result(zipURL.lastPathComponent)
                    channel?.invokeMethod("logsExported", arguments: zipURL.lastPathComponent)
                }
            }
        }
    }

    private enum FilteredExport {
        case success(URL)
        case failure(String)
    }

    private static func writeFilteredLogs(filter: LogFilter) -> FilteredExport {
        guard let files = Logging.fileURLs, !files.isEmpty else {
            return .failure("No Files found!")
        }
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent("flutter_logs_filtered", isDirectory: true)
        defer { try? fm.removeItem(at: tempDir) }

        do {
            try? fm.removeItem(at: tempDir)
            try fm.createDirectory(at: tempDir, withIntermediateDirectories: true, attributes: nil)

            var matchedFiles = [URL]()
            for fileURL in files {
                guard let text = try? String(contentsOf: fileURL, encoding: .utf8) else {
                    print("{\(TAG)} {exportFilteredLogs} {Unable to read \(fileURL.lastPathComponent)} {\(getTimeStamp())}")
                    continue
                }
                let lines = filter.matchingLines(in: text)
                if lines.isEmpty {
                    continue
                }
                let outURL = tempDir.appendingPathComponent(fileURL.lastPathComponent)
                try lines.joined(separator: "\n").write(to: outURL, atomically: true, encoding: .utf8)
                matchedFiles.append(outURL)
            }

            if matchedFiles.isEmpty {
                return .failure("No matching log lines found for the given keywords.")
            }

            guard let documents = fm.urls(for: .documentDirectory, in: .userDomainMask).first else {
                return .failure("Documents directory not found!")
            }
            let zipURL = documents.appendingPathComponent("filtered_logs_\(getTimeStamp()).zip")
            try? fm.removeItem(at: zipURL)
            guard let archive = Archive(url: zipURL, accessMode: .create) else {
                return .failure("Unable to create an Archive!")
            }
            for fileURL in matchedFiles {
                try archive.addEntry(with: fileURL.lastPathComponent, relativeTo: tempDir, compressionMethod: .deflate)
            }
            return .success(zipURL)
        } catch {
            return .failure(error.localizedDescription)
        }
    }

    /// Sends the matching lines through 'logsPrinted': for each file with matches, a header
    /// followed by its matching lines, as on Android.
    static func printFilteredLogs(result: @escaping FlutterResult, filter: LogFilter, channel : FlutterMethodChannel?){
        DispatchQueue.global(qos: .userInitiated).async {
            var output = [String]()
            var message: String
            if let files = Logging.fileURLs, !files.isEmpty {
                for fileURL in files {
                    guard let text = try? String(contentsOf: fileURL, encoding: .utf8) else {
                        continue
                    }
                    let lines = filter.matchingLines(in: text)
                    if !lines.isEmpty {
                        output.append("File: \(fileURL.lastPathComponent) [\(lines.count) match(es)]\n")
                        output.append(contentsOf: lines)
                    }
                }
                message = output.isEmpty ? "No matching log lines found for the given keywords." : "Printed matching lines"
            } else {
                message = "No Files found!"
            }
            DispatchQueue.main.async {
                output.forEach { channel?.invokeMethod("logsPrinted", arguments: $0) }
                result("{\(TAG)} {printFilteredLogs} {\(message)} {\(getTimeStamp())}")
            }
        }
    }

    static func clearLogs(result: @escaping FlutterResult){
        let documentsUrl = Logging.defaultLogsDirectoryURL()
        let fileManager = FileManager.default
        do {
            let directoryContents = try fileManager.contentsOfDirectory(at: documentsUrl!, includingPropertiesForKeys: nil)
            
            let files = directoryContents
            
            for url in files {
                print("{\(TAG)} {clearLogs} {Cleared: \(url.absoluteString) {\(getTimeStamp())}")
                try fileManager.removeItem(at: url)
            }
            
//            let outputPath = NSSearchPathForDirectoriesInDomains(.documentDirectory,.userDomainMask,true)
//
//            for url in outputPath {
//                let u = URL(fileURLWithPath: url)
//                print("{\(TAG)} {clearLogs} {Cleared: \(u) {\(getTimeStamp())}")
//                try fileManager.removeItem(at: u)
//            }
            
            result("{\(TAG)} {clearLogs} {Logs Cleared!)} {\(getTimeStamp())}")
        } catch {
            print(error)
            result("{\(TAG)} {clearLogs} {No Logs found! )} {\(getTimeStamp())}")
        }
    }
    
    static func getTimeStamp()->String{
        let date = Date()
        let dateFormatter = DateFormatter()
        dateFormatter.timeZone = TimeZone(abbreviation: "GMT")
        dateFormatter.locale = NSLocale.current
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return dateFormatter.string(from: date)
    }
    
    static var _dateFormatter: DateFormatter?
    static func dateFormatter() -> DateFormatter {
        if _dateFormatter == nil {
            let dateFormatter = DateFormatter()
            // Fixed locale so LogFilter can parse the timestamps back
            dateFormatter.locale = Locale(identifier: "en_US_POSIX")
            dateFormatter.dateFormat = "y-MM-dd HH:mm:ss.SSS Z"
            _dateFormatter = dateFormatter
        }
        return _dateFormatter!
    }
    
    static func prefix() -> String {
        return dateFormatter().string(from: Date())
    }
    
    static func zipLogs(result: @escaping FlutterResult, zipName:String,eventSink: FlutterEventSink?,channel : FlutterMethodChannel?) {
        
        let  path = NSSearchPathForDirectoriesInDomains(.documentDirectory,.userDomainMask,true).first!
        
        guard var sourceURL = Logging.defaultLogsDirectoryURL()  else {
            exportFailed(result: result, channel: channel, message: "{\(TAG)} {zipData} {Dir not found!} {\(getTimeStamp())}")
            return
        }
        
        let zipName = "\(zipName)_\(getTimeStamp()).zip"
        
        var destinationURL = URL(fileURLWithPath: path)
        destinationURL.appendPathComponent(zipName)
        
        do {
            let fm = FileManager.default
            let items = try fm.contentsOfDirectory(atPath: sourceURL.path)
            
            guard let archive = Archive(url: destinationURL, accessMode: .create) else  {
                exportFailed(result: result, channel: channel, message: "Unable to create an Archive!")
                return
            }
            
            for item in items {
                print("Adding to Zip: \(item)")
                sourceURL = sourceURL.appendingPathComponent("/\(item)")
                
                try archive.addEntry(with: sourceURL.lastPathComponent, relativeTo: sourceURL.deletingLastPathComponent(), compressionMethod: CompressionMethod.deflate)
                
                guard Archive(url: destinationURL, accessMode: .update) != nil else  {
                    exportFailed(result: result, channel: channel, message: "Unable to update the Archive!")
                    return
                }
                
                sourceURL.deleteLastPathComponent()
            }
            
            print("{\(TAG)} {zipLogs} {Zip created: \(destinationURL.lastPathComponent)} {\(getTimeStamp())}")
            
            result(destinationURL.lastPathComponent)
            channel?.invokeMethod("logsExported", arguments: "\(destinationURL.lastPathComponent)")
        } catch {
            exportFailed(result: result, channel: channel, message: "{\(TAG)} {zipLogs} {\(error.localizedDescription)} {\(getTimeStamp())}")
        }
    }
}
