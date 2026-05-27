import Foundation

class PanicParser {
    static let shared = PanicParser()
    
    func parsePanicFile(at path: String) -> PanicReport? {
        let fileManager = FileManager.default
        
        guard fileManager.fileExists(atPath: path) else {
            return nil
        }
        
        do {
            let content = try String(contentsOfFile: path, encoding: .utf8)
            return parsePanicContent(content, filePath: path)
        } catch {
            print("Error reading panic file \(path): \(error)")
            return nil
        }
    }
    
    private func parsePanicContent(_ content: String, filePath: String) -> PanicReport {
        let fileName = (filePath as NSString).lastPathComponent
        let date = extractDate(from: fileName, content: content)
        
        let kernelVersion = extractValue(from: content, pattern: "Kernel version:\\s*(.+?)\n") ?? "Unknown"
        let osVersion = extractValue(from: content, pattern: "OS version:\\s*(.+?)\n") ?? "Unknown"
        
        let panickedTask = extractValue(from: content, pattern: "Panicked task[^:]*:\\s*pid\\s+\\d+:\\s*(.+?)\n") ?? "Unknown"
        let panickedThread = extractValue(from: content, pattern: "Panicked thread:[^:]*:\\s*(.+?)\n") ?? "Unknown"
        
        let backtrace = extractBacktrace(from: content)
        let kernelExtensions = extractKernelExtensions(from: content)
        let loadedKexts = extractLoadedKexts(from: content)
        let panicMessage = extractPanicMessage(from: content)
        let panicSignature = generatePanicSignature(content: content, backtrace: backtrace, kernelExtensions: kernelExtensions)
        
        return PanicReport(
            filePath: filePath,
            fileName: fileName,
            date: date,
            kernelVersion: kernelVersion,
            osVersion: osVersion,
            panickedTask: panickedTask,
            panickedThread: panickedThread,
            backtrace: backtrace,
            kernelExtensions: kernelExtensions,
            loadedKexts: loadedKexts,
            panicMessage: panicMessage,
            panicSignature: panicSignature
        )
    }
    
    private func extractDate(from fileName: String, content: String) -> Date {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd-HHmmss"
        
        if let match = fileName.range(of: "\\d{4}-\\d{2}-\\d{2}-\\d{6}", options: .regularExpression) {
            let dateString = String(fileName[match])
            if let date = dateFormatter.date(from: dateString) {
                return date
            }
        }
        
        dateFormatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let match = content.range(of: "Calendar:\\s*0x[0-9a-fA-F]+\\s+0x[0-9a-fA-F]+", options: .regularExpression) {
            let calendarStr = String(content[match])
            if let timeMatch = calendarStr.range(of: "0x[0-9a-fA-F]+", options: .regularExpression) {
                let hexStr = String(calendarStr[timeMatch])
                if let timestamp = UInt64(hexStr.replacingOccurrences(of: "0x", with: ""), radix: 16) {
                    return Date(timeIntervalSince1970: TimeInterval(timestamp))
                }
            }
        }
        
        if let fileAttrs = try? FileManager.default.attributesOfItem(atPath: fileName),
           let creationDate = fileAttrs[.creationDate] as? Date {
            return creationDate
        }
        
        return Date()
    }
    
    private func extractValue(from content: String, pattern: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: content, range: NSRange(content.startIndex..., in: content)),
              let range = Range(match.range(at: 1), in: content) else {
            return nil
        }
        return String(content[range]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private func extractBacktrace(from content: String) -> [String] {
        guard let backtraceRange = content.range(of: "Panicked thread:[^\n]*\n", options: .regularExpression) else {
            return []
        }
        
        var backtrace: [String] = []
        let remainingContent = content[backtraceRange.upperBound...]
        
        for line in remainingContent.components(separatedBy: .newlines) {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedLine.isEmpty {
                break
            }
            if trimmedLine.contains("lr:") || trimmedLine.contains("Kernel Extensions in backtrace") {
                if trimmedLine.contains("Kernel Extensions in backtrace") {
                    break
                }
                backtrace.append(trimmedLine)
            }
        }
        
        return backtrace
    }
    
    private func extractKernelExtensions(from content: String) -> [KernelExtension] {
        var extensions: [KernelExtension] = []
        
        guard let kextRange = content.range(of: "Kernel Extensions in backtrace:\n", options: .regularExpression) else {
            return extensions
        }
        
        let kextContent = content[kextRange.upperBound...]
        var currentLine = ""
        var isCollecting = false
        
        for line in kextContent.components(separatedBy: .newlines) {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            
            if trimmedLine.isEmpty || trimmedLine.starts(with: "last started kext") || trimmedLine.starts(with: "loaded kexts") {
                break
            }
            
            if trimmedLine.starts(with: "com.") || trimmedLine.starts(with: "   ") {
                if trimmedLine.starts(with: "com.") {
                    if !currentLine.isEmpty {
                        if let kext = parseKextLine(currentLine) {
                            extensions.append(kext)
                        }
                    }
                    currentLine = trimmedLine
                } else {
                    currentLine += " " + trimmedLine
                }
            }
        }
        
        if !currentLine.isEmpty {
            if let kext = parseKextLine(currentLine) {
                extensions.append(kext)
            }
        }
        
        return extensions
    }
    
    private func parseKextLine(_ line: String) -> KernelExtension? {
        let pattern = "([a-zA-Z0-9\\.]+)\\(([^)]+)\\)\\[([A-F0-9-]+)\\]@(0x[0-9a-fA-F]+)->(0x[0-9a-fA-F]+)"
        
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []),
              let match = regex.firstMatch(in: line, range: NSRange(line.startIndex..., in: line)) else {
            return nil
        }
        
        guard let nameRange = Range(match.range(at: 1), in: line),
              let versionRange = Range(match.range(at: 2), in: line),
              let uuidRange = Range(match.range(at: 3), in: line),
              let startRange = Range(match.range(at: 4), in: line),
              let endRange = Range(match.range(at: 5), in: line) else {
            return nil
        }
        
        let name = String(line[nameRange])
        let version = String(line[versionRange])
        let uuid = String(line[uuidRange])
        let addressRange = "\(line[startRange]) - \(line[endRange])"
        
        return KernelExtension(name: name, version: version, uuid: uuid, addressRange: addressRange)
    }
    
    private func extractLoadedKexts(from content: String) -> [String] {
        guard let kextsRange = content.range(of: "loaded kexts:\n", options: .regularExpression) else {
            return []
        }
        
        var kexts: [String] = []
        let kextsContent = content[kextsRange.upperBound...]
        
        for line in kextsContent.components(separatedBy: .newlines) {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedLine.isEmpty {
                break
            }
            if trimmedLine.starts(with: "com.") || trimmedLine.starts(with: "com_") {
                kexts.append(trimmedLine)
            }
        }
        
        return kexts
    }
    
    private func extractPanicMessage(from content: String) -> String {
        if let debuggerMatch = content.range(of: "Debugger message:\\s*(.+?)\n", options: .regularExpression) {
            let matchedContent = content[debuggerMatch]
            if let prefixRange = matchedContent.range(of: "Debugger message:\\s*", options: .regularExpression) {
                let messageStart = prefixRange.upperBound
                let messageContent = matchedContent[messageStart...]
                let fullLine = messageContent.split(separator: "\n").first ?? ""
                return String(fullLine).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return "Unknown panic reason"
    }
    
    private func generatePanicSignature(content: String, backtrace: [String], kernelExtensions: [KernelExtension]) -> String {
        var signatureComponents: [String] = []
        
        if !kernelExtensions.isEmpty {
            signatureComponents.append(contentsOf: kernelExtensions.map { $0.name })
        }
        
        if backtrace.count > 0 {
            let relevantFrames = Array(backtrace.prefix(3))
            signatureComponents.append(contentsOf: relevantFrames)
        }
        
        if signatureComponents.isEmpty {
            signatureComponents.append(content.simpleHash)
        }
        
        return signatureComponents.joined(separator: "|")
    }
}

extension String {
    var simpleHash: String {
        var hash: UInt64 = 1469598103934665603
        for byte in self.utf8 {
            hash ^= UInt64(byte)
            hash &*= 1099511628211
        }
        return String(format: "%016llx", hash)
    }
}
