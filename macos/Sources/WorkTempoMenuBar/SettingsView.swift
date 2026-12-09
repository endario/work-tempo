import WorkTempoCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var model: AppModel
    @State private var historyDays: Int
    @State private var headlineWindowDays: Int
    @State private var refreshCadenceSeconds: Int

    private static let headlineWindowOptions = [7, 14, 30, 60, 90]

    init(model: AppModel) {
        self.model = model
        _historyDays = State(initialValue: model.settings.historyDays)
        _headlineWindowDays = State(initialValue: model.settings.headlineWindowDays)
        _refreshCadenceSeconds = State(initialValue: model.settings.refreshCadenceSeconds)
    }

    private var headlineOptions: [Int] {
        Self.headlineWindowOptions.filter { $0 <= historyDays }
    }

    private var refreshCadenceLabel: String {
        switch refreshCadenceSeconds {
        case 900: "15 minutes"
        case 1_800: "30 minutes"
        case 3_600: "1 hour"
        case 7_200: "2 hours"
        case 14_400: "4 hours"
        default: "\(refreshCadenceSeconds / 60) minutes"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Form {
                Section {
                    Picker("History", selection: $historyDays) {
                        Text("1 month (30d)").tag(30)
                        Text("3 months (90d)").tag(90)
                        Text("6 months (184d)").tag(184)
                        Text("12 months (365d)").tag(365)
                        Text("18 months (548d)").tag(548)
                        Text("24 months (730d)").tag(730)
                    }
                    .onChange(of: historyDays) { _, newValue in
                        if headlineWindowDays > newValue {
                            headlineWindowDays = Self.headlineWindowOptions
                                .filter { $0 <= newValue }
                                .last ?? Self.headlineWindowOptions[0]
                        }
                    }
                    Text("How far back Work Tempo collects and charts.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Picker("Headline window", selection: $headlineWindowDays) {
                        ForEach(headlineOptions, id: \.self) { days in
                            Text("\(days)d").tag(days)
                        }
                    }
                    Text("The rolling window behind the churn/day and total churn hero metrics.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Picker("Refresh cadence", selection: $refreshCadenceSeconds) {
                        Text("15 minutes").tag(900)
                        Text("30 minutes").tag(1_800)
                        Text("1 hour").tag(3_600)
                        Text("2 hours").tag(7_200)
                        Text("4 hours").tag(14_400)
                    }
                    Text("Checks about every \(refreshCadenceLabel) in the background — Work Tempo also refreshes on launch and when your Mac wakes.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Button("Restore Defaults") {
                        historyDays = AppSettings.default.historyDays
                        headlineWindowDays = AppSettings.default.headlineWindowDays
                        refreshCadenceSeconds = AppSettings.default.refreshCadenceSeconds
                    }
                    Spacer()
                    Button("Save") {
                        model.applySettings(AppSettings(
                            historyDays: historyDays,
                            headlineWindowDays: headlineWindowDays,
                            refreshCadenceSeconds: refreshCadenceSeconds
                        ))
                    }
                    .keyboardShortcut(.defaultAction)
                }
            }

            Divider()

            workspacesSection
        }
        .padding(20)
        .frame(width: 420)
        .onAppear {
            historyDays = model.settings.historyDays
            headlineWindowDays = model.settings.headlineWindowDays
            refreshCadenceSeconds = model.settings.refreshCadenceSeconds
        }
    }

    private var workspacesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Workspaces")
                    .font(.headline)
                Spacer()
                Button("Add Workspace\u{2026}") {
                    model.chooseWorkspace()
                }
                .controlSize(.small)
            }

            if model.workspaces.isEmpty {
                Text("No workspaces tracked yet.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
            } else {
                ScrollView {
                    VStack(spacing: 0) {
                        ForEach(Array(model.workspaces.enumerated()), id: \.element.root.path) { index, workspace in
                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(workspace.displayName)
                                        .font(.body.weight(.medium))
                                        .lineLimit(1)
                                    Text((workspace.root.path as NSString).abbreviatingWithTildeInPath)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                        .truncationMode(.middle)
                                }
                                Spacer(minLength: 8)
                                Button(role: .destructive) {
                                    if AppModel.confirmRemoval(of: workspace) {
                                        model.remove(workspace)
                                    }
                                } label: {
                                    Image(systemName: "minus.circle")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Remove \(workspace.displayName)")
                                .help("Remove \(workspace.displayName)\u{2026}")
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)

                            if index < model.workspaces.count - 1 {
                                Divider()
                            }
                        }
                    }
                }
                .frame(maxHeight: 180)
                .background(Color(nsColor: .controlBackgroundColor))
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Color(nsColor: .separatorColor), lineWidth: 1)
                )
            }
        }
    }
}
