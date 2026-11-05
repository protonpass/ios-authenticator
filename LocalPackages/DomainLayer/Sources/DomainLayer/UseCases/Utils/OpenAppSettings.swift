//
//
// OpenAppSettings.swift
// Proton Authenticator - Created on 16/06/2025.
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
//

import CommonUtilities
import Foundation
#if canImport(AppKit)
import AppKit
#endif

#if canImport(UIKit)
import UIKit
#endif

public protocol OpenAppSettingsUseCase: Sendable {
    @MainActor
    func execute()
}

@MainActor
public extension OpenAppSettingsUseCase {
    func callAsFunction() {
        execute()
    }
}

public final class OpenAppSettings: OpenAppSettingsUseCase {
    public init() {}

    @MainActor
    public func execute() {
        #if os(iOS)
        if AppConstants.isMobile {
            iosSettings()
        } else if let url = URL(string: "x-apple.systempreferences:") {
            open(url: url)
        }
        #else
        macSettings()
        #endif
    }
}

@MainActor
private extension OpenAppSettings {
    #if os(macOS)
    func macSettings() {
        if let url = URL(string: "x-apple.systempreferences:") {
            open(url: url)
        }
    }
    #endif

    #if os(iOS)
    func iosSettings() {
        if let settingsURL =
            URL(string: UIApplication.openSettingsURLString) {
            open(url: settingsURL)
        }
    }
    #endif

    func open(url: URL) {
        #if os(iOS)
        UIApplication.shared.open(url)
        #else
        NSWorkspace.shared.open(url)
        #endif
    }
}
