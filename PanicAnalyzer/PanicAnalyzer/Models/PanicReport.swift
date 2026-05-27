import Foundation

struct PanicReport: Identifiable, Hashable {
    let id = UUID()
    let filePath: String
    let fileName: String
    let date: Date
    let kernelVersion: String
    let osVersion: String
    let panickedTask: String
    let panickedThread: String
    let backtrace: [String]
    let kernelExtensions: [KernelExtension]
    let loadedKexts: [String]
    let panicMessage: String
    let panicSignature: String
    
    var displayDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}

struct KernelExtension: Hashable, Identifiable {
    let id = UUID()
    let name: String
    let version: String
    let uuid: String
    let addressRange: String
}

struct PanicGroup: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let signature: String
    let reports: [PanicReport]
    let count: Int
    let isRecurring: Bool
}

enum PanicCategory: String, CaseIterable, Identifiable {
    case all = "All"
    case driver = "Drivers"
    case process = "Processes"
    case kext = "Kernel Extensions"
    
    var id: String { rawValue }
}
