//
// SettingsService.swift
// Proton Authenticator - Created on 19/02/2025.
// Copyright (c) 2025 Proton Technologies AG
//
// This file is part of Proton Authenticator.
//
// Proton Authenticator is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// Proton Authenticator is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with Proton Authenticator. If not, see https://www.gnu.org/licenses/.

import Combine
import CommonUtilities
import Foundation
import Models

@MainActor
public protocol SettingsServicing: Sendable, Observable {
    var isFirstRun: Bool { get }
    var theme: Theme { get }
    var searchBarDisplayMode: SearchBarDisplayMode { get }
    var entryCellConfiguration: EntryCellConfiguration { get }
    var onboarded: Bool { get }
    var showPassBanner: Bool { get }
    var hapticFeedbackEnabled: Bool { get }
    var focusSearchOnLaunch: Bool { get }
    var showFavicons: Bool { get }
    var iCloudSync: Bool { get }
    var folderBackup: Bool { get }
    var backupFolderBookmark: Data? { get }
    /// SHA-256 hex digest of the entry data that was most recently written to the backup file.
    /// Persisted so cold launches with unchanged data do not blindly overwrite today's backup.
    var lastBackupHash: String? { get }
    var fullBackUp: Bool { get }
    var unsupportedScanning: Bool { get }
    var sortOption: SortOption { get }
    var iCloudDisablePromptDismissed: Bool { get }

    func setFirstRun(_ value: Bool)
    func setTheme(_ value: Theme)
    func setSearchBarMode(_ value: SearchBarDisplayMode)
    func setHideEntryCode(_ value: Bool)
    func setTapToRevealCode(_ value: Bool)
    func setDigitStyle(_ value: DigitStyle)
    func setCodeAnimation(_ value: Bool)
    func setOnboarded(_ value: Bool)
    func togglePassBanner(_ value: Bool)
    // periphery:ignore
    func toggleHapticFeedback(_ value: Bool)
    func toggleFocusSearchOnLaunch(_ value: Bool)
    func toggleShowFavicons(_ value: Bool)
    func toggleICloudSync(_ value: Bool)
    func toggleFolderBackup(_ value: Bool)
    func setBackupFolderBookmark(_ data: Data?)
    func setLastBackupHash(_ value: String?)
    func setUnsupportedScanning(_ value: Bool)
    func setSortOption(_ value: SortOption)
    func setICloudDisablePromptDismissed(_ value: Bool)

    /// For QA purpose
    func setFullBackup(_ value: Bool)
}

@MainActor
@Observable
public final class SettingsService: SettingsServicing {
    @ObservationIgnored
    private let store: UserDefaults

    public private(set) var isFirstRun: Bool
    public private(set) var searchBarDisplayMode: SearchBarDisplayMode
    public private(set) var theme: Theme
    public private(set) var entryCellConfiguration: EntryCellConfiguration
    public private(set) var onboarded: Bool
    public private(set) var showPassBanner: Bool
    public private(set) var hapticFeedbackEnabled: Bool
    public private(set) var focusSearchOnLaunch: Bool
    public private(set) var showFavicons: Bool
    public private(set) var iCloudSync: Bool
    public private(set) var folderBackup: Bool
    public private(set) var backupFolderBookmark: Data?
    public private(set) var lastBackupHash: String?
    public private(set) var fullBackUp: Bool
    public private(set) var unsupportedScanning: Bool
    public private(set) var sortOption: SortOption
    public private(set) var iCloudDisablePromptDismissed: Bool

    public init(store: UserDefaults) {
        self.store = store
        store.register(defaults: [
            AppConstants.Settings.isFirstRun: true,
            AppConstants.Settings.hapticFeedbackEnabled: true,
            AppConstants.Settings.iCloudSync: false,
            AppConstants.Settings.folderBackup: false,
            AppConstants.Settings.fullBackUp: false,
            AppConstants.Settings.unsupportedScanning: false,
            AppConstants.Settings.showFaviconsEnabled: true
        ])

        isFirstRun = store.bool(forKey: AppConstants.Settings.isFirstRun)
        fullBackUp = store.bool(forKey: AppConstants.Settings.fullBackUp)

        theme = store.value(for: AppConstants.Settings.theme)
        searchBarDisplayMode = store.value(for: AppConstants.Settings.searchBarMode)
        let digitStyle: DigitStyle = store.value(for: AppConstants.Settings.digitStyle)
        let hideEntryCode = store.bool(forKey: AppConstants.Settings.displayCode)
        let animateCodeChange = store.bool(forKey: AppConstants.Settings.animateCode)
        entryCellConfiguration = .init(hideEntryCode: hideEntryCode,
                                       digitStyle: digitStyle,
                                       animateCodeChange: animateCodeChange,
                                       tapToRevealCode: store.bool(forKey: AppConstants.Settings.tapToRevealCode))
        onboarded = store.bool(forKey: AppConstants.Settings.onboarded)
        showPassBanner = store.bool(forKey: AppConstants.Settings.showPassBanner)
        hapticFeedbackEnabled = store.bool(forKey: AppConstants.Settings.hapticFeedbackEnabled)
        focusSearchOnLaunch = store.bool(forKey: AppConstants.Settings.focusSearchOnLaunchEnabled)
        iCloudSync = store.bool(forKey: AppConstants.Settings.iCloudSync)
        folderBackup = store.bool(forKey: AppConstants.Settings.folderBackup)
        backupFolderBookmark = store.data(forKey: AppConstants.Settings.backupFolderBookmark)
        lastBackupHash = store.string(forKey: AppConstants.Settings.lastBackupHash)
        unsupportedScanning = store.bool(forKey: AppConstants.Settings.unsupportedScanning)
        sortOption = store.value(for: AppConstants.Settings.sortOption)
        iCloudDisablePromptDismissed = store
            .bool(forKey: AppConstants.Settings.iCloudDisablePromptDismissed)
        showFavicons = store.bool(forKey: AppConstants.Settings.showFaviconsEnabled)
    }
}

// MARK: - Setter

public extension SettingsService {
    func setFirstRun(_ value: Bool) {
        update(currentValue: &isFirstRun, newValue: value, key: AppConstants.Settings.isFirstRun)
    }

    func setTheme(_ value: Theme) {
        update(currentValue: &theme, newValue: value, key: AppConstants.Settings.theme)
    }

    func setSearchBarMode(_ value: SearchBarDisplayMode) {
        update(currentValue: &searchBarDisplayMode, newValue: value, key: AppConstants.Settings.searchBarMode)
    }

    func setHideEntryCode(_ value: Bool) {
        guard entryCellConfiguration.hideEntryCode != value else {
            return
        }
        store.set(value, forKey: AppConstants.Settings.displayCode)
        // Tap to reveal is opt-in each time codes get hidden
        let tapToRevealCode = value && entryCellConfiguration.tapToRevealCode
        store.set(tapToRevealCode, forKey: AppConstants.Settings.tapToRevealCode)
        entryCellConfiguration = .init(hideEntryCode: value,
                                       digitStyle: entryCellConfiguration.digitStyle,
                                       animateCodeChange: entryCellConfiguration.animateCodeChange,
                                       tapToRevealCode: tapToRevealCode)
    }

    func setTapToRevealCode(_ value: Bool) {
        guard entryCellConfiguration.tapToRevealCode != value else {
            return
        }
        store.set(value, forKey: AppConstants.Settings.tapToRevealCode)
        entryCellConfiguration = .init(hideEntryCode: entryCellConfiguration.hideEntryCode,
                                       digitStyle: entryCellConfiguration.digitStyle,
                                       animateCodeChange: entryCellConfiguration.animateCodeChange,
                                       tapToRevealCode: value)
    }

    func setDigitStyle(_ value: DigitStyle) {
        guard entryCellConfiguration.digitStyle != value else {
            return
        }
        store.set(value.rawValue, forKey: AppConstants.Settings.digitStyle)
        entryCellConfiguration = .init(hideEntryCode: entryCellConfiguration.hideEntryCode,
                                       digitStyle: value,
                                       animateCodeChange: entryCellConfiguration.animateCodeChange,
                                       tapToRevealCode: entryCellConfiguration.tapToRevealCode)
    }

    func setCodeAnimation(_ value: Bool) {
        guard entryCellConfiguration.animateCodeChange != value else {
            return
        }
        store.set(value, forKey: AppConstants.Settings.animateCode)
        entryCellConfiguration = .init(hideEntryCode: entryCellConfiguration.hideEntryCode,
                                       digitStyle: entryCellConfiguration.digitStyle,
                                       animateCodeChange: value,
                                       tapToRevealCode: entryCellConfiguration.tapToRevealCode)
    }

    func setOnboarded(_ value: Bool) {
        update(currentValue: &onboarded, newValue: value, key: AppConstants.Settings.onboarded)
    }

    func togglePassBanner(_ value: Bool) {
        update(currentValue: &showPassBanner, newValue: value, key: AppConstants.Settings.showPassBanner)
    }

    func toggleHapticFeedback(_ value: Bool) {
        update(currentValue: &hapticFeedbackEnabled,
               newValue: value,
               key: AppConstants.Settings.hapticFeedbackEnabled)
    }

    func toggleFocusSearchOnLaunch(_ value: Bool) {
        update(currentValue: &focusSearchOnLaunch,
               newValue: value,
               key: AppConstants.Settings.focusSearchOnLaunchEnabled)
    }

    func toggleShowFavicons(_ value: Bool) {
        update(currentValue: &showFavicons,
               newValue: value,
               key: AppConstants.Settings.showFaviconsEnabled)
    }

    func toggleICloudSync(_ value: Bool) {
        update(currentValue: &iCloudSync,
               newValue: value,
               key: AppConstants.Settings.iCloudSync)
    }

    func toggleFolderBackup(_ value: Bool) {
        update(currentValue: &folderBackup,
               newValue: value,
               key: AppConstants.Settings.folderBackup)
        if !value {
            setBackupFolderBookmark(nil)
        }
    }

    func setBackupFolderBookmark(_ data: Data?) {
        backupFolderBookmark = data
        if let data {
            store.set(data, forKey: AppConstants.Settings.backupFolderBookmark)
        } else {
            store.removeObject(forKey: AppConstants.Settings.backupFolderBookmark)
        }
    }

    func setLastBackupHash(_ value: String?) {
        lastBackupHash = value
        if let value {
            store.set(value, forKey: AppConstants.Settings.lastBackupHash)
        } else {
            store.removeObject(forKey: AppConstants.Settings.lastBackupHash)
        }
    }

    func setFullBackup(_ value: Bool) {
        update(currentValue: &fullBackUp,
               newValue: value,
               key: AppConstants.Settings.fullBackUp)
    }

    func setUnsupportedScanning(_ value: Bool) {
        update(currentValue: &unsupportedScanning,
               newValue: value,
               key: AppConstants.Settings.unsupportedScanning)
    }

    func setSortOption(_ value: SortOption) {
        update(currentValue: &sortOption,
               newValue: value,
               key: AppConstants.Settings.sortOption)
    }

    func setICloudDisablePromptDismissed(_ value: Bool) {
        update(currentValue: &iCloudDisablePromptDismissed,
               newValue: value,
               key: AppConstants.Settings.iCloudDisablePromptDismissed)
    }
}

private extension SettingsService {
    func update(currentValue: inout Bool, newValue: Bool, key: String) {
        guard newValue != currentValue else { return }
        store.set(newValue, forKey: key)
        currentValue = newValue
    }

    func update<T: IntegerDefaulting>(currentValue: inout T,
                                      newValue: T,
                                      key: String) {
        guard newValue.rawValue != currentValue.rawValue else { return }
        store.set(newValue.rawValue, forKey: key)
        currentValue = newValue
    }
}

private extension UserDefaults {
    func value<T: IntegerDefaulting>(for key: String) -> T {
        guard let number = object(forKey: key) as? Int else {
            return .default
        }
        return T(rawValue: number) ?? .default
    }
}
