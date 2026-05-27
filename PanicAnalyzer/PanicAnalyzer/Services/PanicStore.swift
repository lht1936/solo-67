import Foundation
import Combine

class PanicStore: ObservableObject {
    @Published var reports: [PanicReport] = []
    @Published var isLoading = false
    @Published var error: String? = nil
    
    private let diagnosticReportsPath = "/Library/Logs/DiagnosticReports"
    
    init() {
        loadPanicLogs()
    }
    
    func loadPanicLogs() {
        isLoading = true
        error = nil
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            var newReports: [PanicReport] = []
            
            let fileManager = FileManager.default
            
            guard let files = try? fileManager.contentsOfDirectory(atPath: self.diagnosticReportsPath) else {
                DispatchQueue.main.async {
                    self.error = "Cannot access \(self.diagnosticReportsPath)"
                    self.isLoading = false
                }
                return
            }
            
            let panicFiles = files.filter {
                $0.hasSuffix(".panic") ||
                $0.hasSuffix(".ips") && $0.contains("Panic") ||
                $0.hasPrefix(".contents") && $0.hasSuffix(".panic")
            }
            
            for fileName in panicFiles {
                let filePath = (self.diagnosticReportsPath as NSString).appendingPathComponent(fileName)
                if let report = PanicParser.shared.parsePanicFile(at: filePath) {
                    newReports.append(report)
                }
            }
            
            newReports.sort { $0.date > $1.date }
            
            DispatchQueue.main.async {
                self.reports = newReports
                self.isLoading = false
            }
        }
    }
    
    func groupByDriver() -> [PanicGroup] {
        var groups: [String: [PanicReport]] = [:]
        
        for report in reports {
            for kext in report.kernelExtensions {
                let name = kext.name
                var reportsList = groups[name] ?? []
                reportsList.append(report)
                groups[name] = reportsList
            }
        }
        
        return groups.map { name, reports in
            PanicGroup(
                name: name,
                signature: name,
                reports: reports.sorted { $0.date > $1.date },
                count: reports.count,
                isRecurring: reports.count > 1
            )
        }.sorted { $0.count > $1.count }
    }
    
    func groupByProcess() -> [PanicGroup] {
        var groups: [String: [PanicReport]] = [:]
        
        for report in reports {
            let processName = report.panickedTask
            var reportsList = groups[processName] ?? []
            reportsList.append(report)
            groups[processName] = reportsList
        }
        
        return groups.map { name, reports in
            PanicGroup(
                name: name,
                signature: name,
                reports: reports.sorted { $0.date > $1.date },
                count: reports.count,
                isRecurring: reports.count > 1
            )
        }.sorted { $0.count > $1.count }
    }
    
    func groupByKext() -> [PanicGroup] {
        var groups: [String: [PanicReport]] = [:]
        
        for report in reports {
            for kextName in report.loadedKexts {
                let components = kextName.components(separatedBy: .whitespaces)
                let name = components.first ?? kextName
                var reportsList = groups[name] ?? []
                reportsList.append(report)
                groups[name] = reportsList
            }
        }
        
        return groups.map { name, reports in
            PanicGroup(
                name: name,
                signature: name,
                reports: reports.sorted { $0.date > $1.date },
                count: reports.count,
                isRecurring: reports.count > 1
            )
        }.sorted { $0.count > $1.count }
    }
    
    func groupBySignature() -> [PanicGroup] {
        var groups: [String: [PanicReport]] = [:]
        
        for report in reports {
            let signature = report.panicSignature
            var reportsList = groups[signature] ?? []
            reportsList.append(report)
            groups[signature] = reportsList
        }
        
        return groups.map { signature, reports in
            let groupName = reports.first?.kernelExtensions.first?.name ??
                           reports.first?.panickedTask ??
                           "Unknown Group"
            return PanicGroup(
                name: groupName,
                signature: signature,
                reports: reports.sorted { $0.date > $1.date },
                count: reports.count,
                isRecurring: reports.count > 1
            )
        }.sorted { $0.count > $1.count }
    }
    
    var recurringProblems: [PanicGroup] {
        groupBySignature().filter { $0.isRecurring }
    }
    
    var reportsByDate: [Date: [PanicReport]] {
        let calendar = Calendar.current
        return Dictionary(grouping: reports) { report in
            calendar.startOfDay(for: report.date)
        }
    }
    
    var dateRange: (start: Date, end: Date)? {
        guard let first = reports.first, let last = reports.last else {
            return nil
        }
        return (start: last.date, end: first.date)
    }
}
