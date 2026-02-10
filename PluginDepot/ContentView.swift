//
//  ContentView.swift
//  PluginDepot
//
//  Created by Paul Fourment on 2/10/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = PluginViewModel()
    @State private var selectedTab: SidebarTab = .plugins
    
    var body: some View {
        if selectedTab == .plugins {
            // Three-column layout for plugins tab
            NavigationSplitView(columnVisibility: .constant(.all)) {
                LeftSidebarView(viewModel: viewModel, selectedTab: $selectedTab)
                    .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 250)
            } content: {
                MainContentView(viewModel: viewModel, selectedTab: selectedTab)
                    .navigationSplitViewColumnWidth(min: 300, ideal: 400, max: 600)
            } detail: {
                if let selectedPlugin = viewModel.selectedPlugin {
                    RightDetailView(plugin: selectedPlugin, viewModel: viewModel)
                        .navigationSplitViewColumnWidth(min: 300, ideal: 350, max: 500)
                } else {
                    EmptyDetailView()
                }
            }
        } else {
            // Two-column layout for other tabs
            NavigationSplitView {
                LeftSidebarView(viewModel: viewModel, selectedTab: $selectedTab)
                    .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 250)
            } detail: {
                MainContentView(viewModel: viewModel, selectedTab: selectedTab)
            }
        }
    }
}

// MARK: - Left Sidebar

enum SidebarTab: String, CaseIterable {
    case plugins = "Plugins"
    case backups = "Backups"
    case orphaned = "Orphaned Files"
    
    var icon: String {
        switch self {
        case .plugins: return "music.note.list"
        case .backups: return "externaldrive"
        case .orphaned: return "doc.text.magnifyingglass"
        }
    }
}

struct LeftSidebarView: View {
    @ObservedObject var viewModel: PluginViewModel
    @Binding var selectedTab: SidebarTab
    
    var body: some View {
        VStack(spacing: 0) {
            // Tab Selection
            VStack(spacing: 8) {
                ForEach(SidebarTab.allCases, id: \.self) { tab in
                    Button(action: { selectedTab = tab }) {
                        HStack {
                            Image(systemName: tab.icon)
                                .frame(width: 20)
                            Text(tab.rawValue)
                            Spacer()
                            if tab == .plugins {
                                Text("\(viewModel.plugins.count)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            } else if tab == .orphaned {
                                Text("\(viewModel.orphanedFiles.count)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(selectedTab == tab ? Color.accentColor.opacity(0.15) : Color.clear)
                        .cornerRadius(6)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
            
            Divider()
            
            Spacer()
            
            Divider()
            
            // Bottom Controls
            HStack(spacing: 16) {
                Button(action: { /* Settings */ }) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 20))
                }
                .buttonStyle(.plain)
                
                Spacer()
                
                Button(action: { viewModel.scanPlugins() }) {
                    HStack {
                        if viewModel.isScanning {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text("Scan")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.isScanning)
            }
            .padding()
        }
    }
}

// MARK: - Main Content View

struct MainContentView: View {
    @ObservedObject var viewModel: PluginViewModel
    let selectedTab: SidebarTab
    @State private var searchText = ""
    @State private var selectedFormat: PluginDepotCore.PluginFormat?
    
    var filteredPlugins: [PluginDepotCore.Plugin] {
        var plugins = viewModel.plugins
        
        if !searchText.isEmpty {
            plugins = plugins.filter { plugin in
                plugin.name.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        if let format = selectedFormat {
            plugins = plugins.filter { $0.format == format }
        }
        
        return plugins
    }
    
    var body: some View {
        Group {
            switch selectedTab {
            case .plugins:
                pluginsView
            case .backups:
                backupsView
            case .orphaned:
                orphanedFilesView
            }
        }
        .navigationTitle("PluginDepot")
    }
    
    private var pluginsView: some View {
        VStack(spacing: 0) {
            // Stats at top
            HStack(spacing: 12) {
                StatCard(title: "Total", value: "\(viewModel.plugins.count)", color: .blue)
                StatCard(title: "VST", value: "\(viewModel.plugins.filter { $0.format == .vst2 || $0.format == .vst3 }.count)", color: .green)
                StatCard(title: "AU", value: "\(viewModel.plugins.filter { $0.format == .au }.count)", color: .orange)
                StatCard(title: "AAX", value: "\(viewModel.plugins.filter { $0.format == .aax }.count)", color: .purple)
            }
            .padding()
            
            // Format Filter
            Picker("", selection: $selectedFormat) {
                Text("All Formats").tag(PluginDepotCore.PluginFormat?.none)
                Text("VST2").tag(PluginDepotCore.PluginFormat?.some(.vst2))
                Text("VST3").tag(PluginDepotCore.PluginFormat?.some(.vst3))
                Text("Audio Unit").tag(PluginDepotCore.PluginFormat?.some(.au))
                Text("AAX").tag(PluginDepotCore.PluginFormat?.some(.aax))
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)
            
            Divider()
                .padding(.vertical, 8)
            
            // Plugin List
            List(filteredPlugins, id: \.id, selection: $viewModel.selectedPluginID) { plugin in
                PluginListRow(plugin: plugin)
                    .tag(plugin.id)
            }
            .searchable(text: $searchText, prompt: "Search plugins")
            .overlay {
                if viewModel.isScanning {
                    VStack {
                        ProgressView("Scanning plugins...")
                            .padding()
                            .background(.regularMaterial)
                            .cornerRadius(10)
                    }
                } else if viewModel.plugins.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No Plugins Found")
                            .font(.headline)
                        Text("Click Scan to scan your system")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }
    
    private var backupsView: some View {
        VStack(spacing: 16) {
            Image(systemName: "externaldrive")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            Text("Backup History")
                .font(.title2)
            Text("Your plugin backups will appear here")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var orphanedFilesView: some View {
        VStack(spacing: 0) {
            if viewModel.orphanedFiles.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 64))
                        .foregroundColor(.green)
                    Text("No Orphaned Files")
                        .font(.title2)
                    Text("Your system looks clean!")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Button("Scan for Orphaned Files") {
                        viewModel.scanOrphanedFiles()
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.top)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(viewModel.orphanedFiles, id: \.self) { path in
                    HStack {
                        Image(systemName: "doc.text")
                            .foregroundColor(.orange)
                        Text(path)
                            .font(.system(.body, design: .monospaced))
                            .lineLimit(2)
                    }
                }
            }
        }
    }
}

// MARK: - Plugin List Row

struct PluginListRow: View {
    let plugin: PluginDepotCore.Plugin
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(plugin.name)
                .font(.headline)
            HStack {
                Label(plugin.format.displayName, systemImage: formatIcon(plugin.format))
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text("•")
                    .foregroundColor(.secondary)
                Text("v\(plugin.version)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
    
    func formatIcon(_ format: PluginDepotCore.PluginFormat) -> String {
        switch format {
        case .vst2, .vst3: return "waveform"
        case .au: return "hifispeaker"
        case .aax: return "headphones"
        }
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let title: String
    let value: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }
}

// MARK: - Right Detail View

struct RightDetailView: View {
    let plugin: PluginDepotCore.Plugin
    @ObservedObject var viewModel: PluginViewModel
    @State private var showingUninstallConfirm = false
    @State private var confirmationText = ""
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Section 1: Icon, Name, Version, Type, Size
                VStack(spacing: 12) {
                    // Plugin Icon
                    Image(systemName: formatIcon(plugin.format))
                        .font(.system(size: 60))
                        .foregroundColor(.accentColor)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 20)
                    
                    // Plugin Name
                    Text(plugin.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                    
                    // Details Grid
                    VStack(spacing: 8) {
                        DetailRow(label: "Version", value: plugin.version)
                        DetailRow(label: "Type", value: plugin.format.displayName)
                        DetailRow(label: "Path", value: plugin.installPath)
                            .lineLimit(2)
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 8)
                
                Divider()
                
                // Section 2: Related Files
                VStack(alignment: .leading, spacing: 12) {
                    Text("Related Files")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    VStack(spacing: 0) {
                        RelatedFileRow(
                            icon: "music.note",
                            label: "Presets",
                            count: plugin.presetCount,
                            color: .blue
                        )
                        
                        Divider()
                            .padding(.leading, 48)
                        
                        RelatedFileRow(
                            icon: "folder",
                            label: "Libraries",
                            count: plugin.libraryCount,
                            color: .green
                        )
                        
                        Divider()
                            .padding(.leading, 48)
                        
                        RelatedFileRow(
                            icon: "gearshape",
                            label: "Preferences",
                            count: plugin.preferenceCount,
                            color: .orange
                        )
                    }
                    .background(Color(nsColor: .controlBackgroundColor))
                    .cornerRadius(8)
                    .padding(.horizontal)
                }
                
                Divider()
                
                // Section 3: Actions
                VStack(spacing: 10) {
                    Button(action: { viewModel.revealInFinder(plugin: plugin) }) {
                        HStack {
                            Image(systemName: "folder")
                            Text("Show in Finder")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color(nsColor: .controlBackgroundColor))
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: { viewModel.showExportDialog(for: plugin) }) {
                        HStack(spacing: 8) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 13, weight: .medium))
                            Text("Export Plugin")
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.regular)
                    
                    Button(action: { 
                        confirmationText = ""
                        showingUninstallConfirm = true
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "trash")
                                .font(.system(size: 13, weight: .medium))
                            Text("Uninstall Plugin")
                                .font(.system(size: 13, weight: .medium))
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.regular)
                    .tint(.red)
                }
                .padding(.horizontal)
                .padding(.bottom, 20)
            }
        }
        .alert("Uninstall \(plugin.name)", isPresented: $showingUninstallConfirm) {
            TextField("\(plugin.name)", text: $confirmationText)
            Button("Cancel", role: .cancel) {
                confirmationText = ""
            }
            Button("Uninstall", role: .destructive) {
                viewModel.uninstallPlugin(plugin)
                confirmationText = ""
            }
            .disabled(confirmationText != plugin.name)
        } message: {
            Text("This will permanently delete the plugin and all related files.\n\nType '\(plugin.name)' to confirm.")
        }
    }
    
    func formatIcon(_ format: PluginDepotCore.PluginFormat) -> String {
        switch format {
        case .vst2, .vst3: return "waveform.circle.fill"
        case .au: return "hifispeaker.fill"
        case .aax: return "headphones.circle.fill"
        }
    }
}

struct DetailRow: View {
    let label: String
    let value: String
    
    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
                .font(.subheadline)
            Spacer()
            Text(value)
                .font(.subheadline)
                .textSelection(.enabled)
        }
    }
}

struct RelatedFileRow: View {
    let icon: String
    let label: String
    let count: Int
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(color)
                .frame(width: 24)
            
            Text(label)
                .font(.subheadline)
            
            Spacer()
            
            Text("\(count)")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Image(systemName: "chevron.right")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 12)
    }
}

// MARK: - Empty Detail View

struct EmptyDetailView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "music.note.list")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            Text("Select a Plugin")
                .font(.title2)
            Text("Choose a plugin to view details")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ContentView()
}
