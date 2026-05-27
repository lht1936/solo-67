import SwiftUI

@main
struct PanicAnalyzerApp: App {
    @StateObject private var panicStore = PanicStore()
    
    var body: some Scene {
        WindowGroup("Kernel Panic Analyzer") {
            ContentView()
                .environmentObject(panicStore)
                .frame(minWidth: 900, minHeight: 600)
        }
        .windowStyle(.titleBar)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("Refresh Panic Logs") {
                    panicStore.loadPanicLogs()
                }
                .keyboardShortcut("r", modifiers: .command)
            }
        }
    }
}
