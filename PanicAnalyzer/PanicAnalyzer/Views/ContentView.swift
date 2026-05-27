import SwiftUI

struct ContentView: View {
    @EnvironmentObject var panicStore: PanicStore
    @State private var selectedCategory: PanicCategory = .all
    @State private var selectedReport: PanicReport?
    @State private var selectedGroup: PanicGroup?
    @State private var searchText = ""
    
    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                categoryPicker
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                
                Divider()
                
                if panicStore.isLoading {
                    ProgressView("Loading panic logs...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let error = panicStore.error {
                    VStack {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.orange)
                        Text(error)
                            .multilineTextAlignment(.center)
                            .padding()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    sidebarContent
                }
            }
            .navigationSplitViewColumnWidth(min: 300, ideal: 350)
        } detail: {
            detailContent
        }
        .searchable(text: $searchText, placement: .sidebar)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { panicStore.loadPanicLogs() }) {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Refresh")
            }
        }
    }
    
    private var categoryPicker: some View {
        Picker("Category", selection: $selectedCategory) {
            ForEach(PanicCategory.allCases) { category in
                Text(category.rawValue).tag(category)
            }
        }
        .pickerStyle(.segmented)
    }
    
    private var sidebarContent: some View {
        List(selection: $selectedReport) {
            if selectedCategory == .all {
                allReportsSection
            } else if selectedCategory == .driver {
                driverGroupsSection
            } else if selectedCategory == .process {
                processGroupsSection
            } else if selectedCategory == .kext {
                kextGroupsSection
            }
        }
        .listStyle(.sidebar)
    }
    
    private var allReportsSection: some View {
        Section("All Panic Reports (\(filteredReports.count))") {
            ForEach(filteredReports) { report in
                NavigationLink(value: report) {
                    ReportRow(report: report)
                }
            }
        }
    }
    
    private var driverGroupsSection: some View {
        Section("By Driver (\(panicStore.groupByDriver().count))") {
            ForEach(panicStore.groupByDriver()) { group in
                GroupRow(group: group, selectedGroup: $selectedGroup)
                    .tag(group)
            }
        }
    }
    
    private var processGroupsSection: some View {
        Section("By Process (\(panicStore.groupByProcess().count))") {
            ForEach(panicStore.groupByProcess()) { group in
                GroupRow(group: group, selectedGroup: $selectedGroup)
                    .tag(group)
            }
        }
    }
    
    private var kextGroupsSection: some View {
        Section("By Kernel Extension (\(panicStore.groupByKext().count))") {
            ForEach(panicStore.groupByKext()) { group in
                GroupRow(group: group, selectedGroup: $selectedGroup)
                    .tag(group)
            }
        }
    }
    
    private var filteredReports: [PanicReport] {
        if searchText.isEmpty {
            return panicStore.reports
        }
        return panicStore.reports.filter { report in
            report.fileName.localizedCaseInsensitiveContains(searchText) ||
            report.panickedTask.localizedCaseInsensitiveContains(searchText) ||
            report.kernelExtensions.contains { $0.name.localizedCaseInsensitiveContains(searchText) }
        }
    }
    
    @ViewBuilder
    private var detailContent: some View {
        if let report = selectedReport {
            ReportDetailView(report: report)
        } else if let group = selectedGroup {
            GroupDetailView(group: group, selectedReport: $selectedReport)
        } else if panicStore.reports.isEmpty {
            EmptyStateView()
        } else {
            Text("Select a report or group to view details")
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct ReportRow: View {
    let report: PanicReport
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: "exclamationmark.octagon.fill")
                    .foregroundColor(.red)
                Text(report.panickedTask)
                    .font(.headline)
                    .lineLimit(1)
            }
            
            Text(report.displayDate)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(report.osVersion)
                .font(.caption2)
                .foregroundColor(.tertiary)
        }
        .padding(.vertical, 4)
    }
}

struct GroupRow: View {
    let group: PanicGroup
    @Binding var selectedGroup: PanicGroup?
    
    var body: some View {
        Button(action: { selectedGroup = group }) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        if group.isRecurring {
                            Image(systemName: "repeat.circle.fill")
                                .foregroundColor(.orange)
                        }
                        Text(group.name)
                            .font(.headline)
                            .lineLimit(1)
                    }
                    
                    Text("\(group.count) occurrence\(group.count > 1 ? "s" : "")")
                        .font(.caption)
                        .foregroundColor(group.isRecurring ? .orange : .secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundColor(.tertiary)
            }
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct EmptyStateView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.seal")
                .font(.system(size: 64))
                .foregroundColor(.green)
            Text("No Kernel Panics Found")
                .font(.title)
            Text("Your system appears to be running smoothly.")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
