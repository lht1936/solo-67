import SwiftUI

struct GroupDetailView: View {
    let group: PanicGroup
    @Binding var selectedReport: PanicReport?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerSection
                Divider()
                timelineSection
                Divider()
                reportsListSection
            }
            .padding()
        }
    }
    
    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: group.isRecurring ? "repeat.circle.fill" : "cube")
                    .font(.system(size: 40))
                    .foregroundColor(group.isRecurring ? .orange : .blue)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(group.name)
                        .font(.title)
                        .fontWeight(.bold)
                    
                    HStack(spacing: 8) {
                        if group.isRecurring {
                            Label("Recurring Issue", systemImage: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.orange.opacity(0.2))
                                .foregroundColor(.orange)
                                .cornerRadius(4)
                        }
                        
                        Text("\(group.count) occurrence\(group.count > 1 ? "s" : "")")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            if let firstDate = group.reports.last?.displayDate,
               let lastDate = group.reports.first?.displayDate {
                HStack {
                    Label("First occurrence: \(firstDate)", systemImage: "calendar")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Label("Latest: \(lastDate)", systemImage: "clock")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    private var timelineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Occurrence Timeline", systemImage: "calendar.day.timeline.left")
            
            TimelineView(reports: group.reports)
                .frame(height: 60)
                .padding(.horizontal, 8)
        }
    }
    
    private var reportsListSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "All Reports", systemImage: "list.bullet.rectangle")
            
            VStack(spacing: 8) {
                ForEach(group.reports) { report in
                    Button(action: { selectedReport = report }) {
                        ReportListItem(report: report)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct TimelineView: View {
    let reports: [PanicReport]
    
    var body: some View {
        GeometryReader { geometry in
            let sortedReports = reports.sorted { $0.date < $1.date }
            let dates = sortedReports.map { $0.date }
            
            guard let minDate = dates.first,
                  let maxDate = dates.last else {
                return AnyView(EmptyView())
            }
            
            let timeRange = maxDate.timeIntervalSince(minDate)
            
            return AnyView(
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 4)
                        .cornerRadius(2)
                    
                    ForEach(Array(sortedReports.enumerated()), id: \.element.id) { index, report in
                        let position = timeRange > 0 ?
                            CGFloat(report.date.timeIntervalSince(minDate) / timeRange) * (geometry.size.width - 16) :
                            geometry.size.width / 2
                        
                        Circle()
                            .fill(report == reports.first ? Color.orange : Color.blue)
                            .frame(width: 12, height: 12)
                            .overlay(
                                Circle()
                                    .stroke(Color.white, lineWidth: 2)
                            )
                            .offset(x: position)
                    }
                }
            )
        }
    }
}

struct ReportListItem: View {
    let report: PanicReport
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.text")
                .foregroundColor(.accentColor)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(report.displayDate)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(report.osVersion)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.tertiary)
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor))
        .cornerRadius(8)
        .contentShape(Rectangle())
    }
}
