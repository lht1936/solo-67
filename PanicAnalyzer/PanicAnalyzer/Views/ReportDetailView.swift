import SwiftUI

struct ReportDetailView: View {
    let report: PanicReport
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection
                Divider()
                basicInfoSection
                Divider()
                kernelExtensionsSection
                Divider()
                backtraceSection
                Divider()
                loadedKextsSection
            }
            .padding()
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.octagon.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.red)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(report.panickedTask)
                        .font(.title)
                        .fontWeight(.bold)
                    Text(report.displayDate)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            
            Text(report.panicMessage)
                .font(.headline)
                .foregroundColor(.red)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.red.opacity(0.1))
                .cornerRadius(8)
        }
    }
    
    private var basicInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Basic Information", systemImage: "info.circle")
            
            LazyVGrid(columns: [
                GridItem(.flexible(), alignment: .leading),
                GridItem(.flexible(), alignment: .leading)
            ], spacing: 12) {
                InfoRow(label: "File Name", value: report.fileName)
                InfoRow(label: "OS Version", value: report.osVersion)
                InfoRow(label: "Kernel Version", value: report.kernelVersion)
                InfoRow(label: "Panicked Thread", value: report.panickedThread)
            }
        }
    }
    
    private var kernelExtensionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Kernel Extensions in Backtrace", systemImage: "puzzlepiece.extension")
            
            if report.kernelExtensions.isEmpty {
                Text("No kernel extensions found in backtrace")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                ForEach(report.kernelExtensions) { kext in
                    KextCard(kext: kext)
                }
            }
        }
    }
    
    private var backtraceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Backtrace", systemImage: "list.number")
            
            if report.backtrace.isEmpty {
                Text("No backtrace available")
                    .foregroundColor(.secondary)
                    .italic()
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(report.backtrace.enumerated()), id: \.offset) { index, frame in
                        HStack(alignment: .top) {
                            Text("\(index + 1).")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .frame(width: 24, alignment: .trailing)
                            Text(frame)
                                .font(.caption)
                                .monospaced()
                        }
                    }
                }
                .padding(12)
                .background(Color(nsColor: .textBackgroundColor))
                .cornerRadius(8)
            }
        }
    }
    
    private var loadedKextsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Loaded Kernel Extensions", systemImage: "square.stack.3d.down.right")
            
            Text("\(report.loadedKexts.count) extensions loaded")
                .font(.caption)
                .foregroundColor(.secondary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(report.loadedKexts.prefix(20), id: \.self) { kext in
                        Text(kext.components(separatedBy: .whitespaces).first ?? kext)
                            .font(.caption2)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(4)
                    }
                    if report.loadedKexts.count > 20 {
                        Text("+\(report.loadedKexts.count - 20) more")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }
}

struct SectionHeader: View {
    let title: String
    let systemImage: String
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: systemImage)
                .foregroundColor(.accentColor)
            Text(title)
                .font(.headline)
        }
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
            Text(value)
                .font(.body)
                .lineLimit(2)
        }
    }
}

struct KextCard: View {
    let kext: KernelExtension
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "puzzlepiece.extension.fill")
                .foregroundColor(.purple)
                .font(.title2)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(kext.name)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                HStack(spacing: 12) {
                    Label(kext.version, systemImage: "number")
                    Label(kext.uuid, systemImage: "barcode")
                        .lineLimit(1)
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(12)
        .background(Color.purple.opacity(0.1))
        .cornerRadius(8)
    }
}
