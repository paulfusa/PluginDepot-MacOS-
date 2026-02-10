//
//  PluginViewModel.swift
//  PluginDepot
//
//  View model for managing plugin state and operations
//

import Foundation
import SwiftUI
import Combine

@MainActor
class PluginViewModel: ObservableObject {
    @Published var plugins: [PluginDepotCore.Plugin] = []
    @Published var selectedPluginID: String?
    @Published var isScanning = false
    @Published var orphanedFiles: [String] = []
    @Published var errorMessage: String?
    @Published var showingBackupAlert = false
    @Published var showingUninstallAlert = false
    @Published var showingExportAlert = false
    
    var selectedPlugin: PluginDepotCore.Plugin? {
        guard let id = selectedPluginID else { return nil }
        return plugins.first { $0.id == id }
    }
    
    init() {
        scanPlugins()
    }
    
    func scanPlugins() {
        isScanning = true
        errorMessage = nil
        
        Task.detached {
            // Run scan on background thread
            let scannedPlugins = PluginDepotCore.scanPlugins() ?? []
            
            // Update UI on main thread
            await MainActor.run {
                self.plugins = scannedPlugins.sorted { $0.name < $1.name }
                self.isScanning = false
            }
        }
    }
    
    func scanOrphanedFiles() {
        Task.detached {
            let orphaned = PluginDepotCore.detectOrphanedFiles() ?? []
            
            await MainActor.run {
                self.orphanedFiles = orphaned
            }
        }
    }
    
    func showBackupDialog(for plugin: PluginDepotCore.Plugin) {
        selectedPluginID = plugin.id
        showingBackupAlert = true
    }
    
    func showUninstallDialog(for plugin: PluginDepotCore.Plugin) {
        selectedPluginID = plugin.id
        showingUninstallAlert = true
    }
    
    func showExportDialog(for plugin: PluginDepotCore.Plugin) {
        selectedPluginID = plugin.id
        showingExportAlert = true
    }
    
    func revealInFinder(plugin: PluginDepotCore.Plugin) {
        let url = URL(fileURLWithPath: plugin.installPath)
        NSWorkspace.shared.selectFile(url.path, inFileViewerRootedAtPath: url.deletingLastPathComponent().path)
    }
    
    func backupPlugin(_ plugin: PluginDepotCore.Plugin, to directory: URL) {
        Task {
            // Get a fresh scan to get the list pointer
            guard let listPtr = plugindepot_scan_plugins() else {
                await MainActor.run {
                    self.errorMessage = "Failed to scan plugins"
                }
                return
            }
            defer { plugindepot_free_plugin_list(listPtr) }
            
            // Find the plugin index
            let count = Int(plugindepot_plugin_list_count(listPtr))
            var pluginIndex: Int?
            
            for i in 0..<count {
                if let cPlugin = plugindepot_plugin_list_get(listPtr, Int32(i)) {
                    defer { plugindepot_free_plugin(cPlugin) }
                    let name = String(cString: cPlugin.pointee.name)
                    if name == plugin.name {
                        pluginIndex = i
                        break
                    }
                }
            }
            
            guard let index = pluginIndex else {
                await MainActor.run {
                    self.errorMessage = "Plugin not found"
                }
                return
            }
            
            let result = PluginDepotCore.backupPlugin(at: index, listPtr: listPtr, to: directory.path)
            
            await MainActor.run {
                if let backupPath = result {
                    print("Backup saved to: \(backupPath)")
                } else {
                    self.errorMessage = "Backup failed"
                }
            }
        }
    }
    
    func uninstallPlugin(_ plugin: PluginDepotCore.Plugin) {
        Task {
            // Get a fresh scan to get the list pointer
            guard let listPtr = plugindepot_scan_plugins() else {
                await MainActor.run {
                    self.errorMessage = "Failed to scan plugins"
                }
                return
            }
            defer { plugindepot_free_plugin_list(listPtr) }
            
            // Find the plugin index
            let count = Int(plugindepot_plugin_list_count(listPtr))
            var pluginIndex: Int?
            
            for i in 0..<count {
                if let cPlugin = plugindepot_plugin_list_get(listPtr, Int32(i)) {
                    defer { plugindepot_free_plugin(cPlugin) }
                    let name = String(cString: cPlugin.pointee.name)
                    if name == plugin.name {
                        pluginIndex = i
                        break
                    }
                }
            }
            
            guard let index = pluginIndex else {
                await MainActor.run {
                    self.errorMessage = "Plugin not found"
                }
                return
            }
            
            let success = PluginDepotCore.uninstallPlugin(at: index, listPtr: listPtr)
            
            await MainActor.run {
                if success {
                    self.scanPlugins()
                } else {
                    self.errorMessage = "Uninstall failed"
                }
            }
        }
    }
    
    func exportPlugin(_ plugin: PluginDepotCore.Plugin, to directory: URL) {
        Task {
            // Get a fresh scan to get the list pointer
            guard let listPtr = plugindepot_scan_plugins() else {
                await MainActor.run {
                    self.errorMessage = "Failed to scan plugins"
                }
                return
            }
            defer { plugindepot_free_plugin_list(listPtr) }
            
            // Find the plugin index
            let count = Int(plugindepot_plugin_list_count(listPtr))
            var pluginIndex: Int?
            
            for i in 0..<count {
                if let cPlugin = plugindepot_plugin_list_get(listPtr, Int32(i)) {
                    defer { plugindepot_free_plugin(cPlugin) }
                    let name = String(cString: cPlugin.pointee.name)
                    if name == plugin.name {
                        pluginIndex = i
                        break
                    }
                }
            }
            
            guard let index = pluginIndex else {
                await MainActor.run {
                    self.errorMessage = "Plugin not found"
                }
                return
            }
            
            let result = PluginDepotCore.exportPlugin(at: index, listPtr: listPtr, to: directory.path)
            
            await MainActor.run {
                if let exportPath = result {
                    print("Export saved to: \(exportPath)")
                } else {
                    self.errorMessage = "Export failed"
                }
            }
        }
    }
}
