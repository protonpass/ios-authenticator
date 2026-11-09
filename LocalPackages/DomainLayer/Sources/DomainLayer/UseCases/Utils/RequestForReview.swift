//
// RequestForReview.swift
// Proton Authenticator - Created on 17/06/2025.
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

import DataLayer
import Foundation
#if os(iOS)
import StoreKit
import UIKit
#endif

public protocol RequestForReviewUseCase: Sendable {
    @MainActor
    func callAsFunction()
}

// @MainActor
// public extension RequestForReviewUseCase {
//    func callAsFunction() {
//        execute()
//    }
// }

@MainActor
public final class RequestForReview: RequestForReviewUseCase {
    private let entryDataService: any EntryDataServiceProtocol
    private let logger: any LoggerProtocol
    private let bundle: Bundle
    private let userDefaults: UserDefaults
    private let now: () -> Date
    private let present: @MainActor () -> Bool

    private let lastAskKey = "lastAskForReviewDate"
    /// Some iOS versions ignore Apple's 3-per-365-days limit and show the prompt every time,
    /// so we delay with a min interval before prompting to workaround this
    private let minInterval: TimeInterval = 7 * 24 * 60 * 60

    /// `present` shows the system prompt and returns `false` when it couldn't be requested
    public init(entryDataService: any EntryDataServiceProtocol,
                logger: any LoggerProtocol,
                bundle: Bundle,
                userDefaults: UserDefaults,
                now: @escaping () -> Date = Date.init,
                present: @escaping @MainActor () -> Bool = RequestForReview.presentReviewPrompt) {
        self.entryDataService = entryDataService
        self.logger = logger
        self.bundle = bundle
        self.userDefaults = userDefaults
        self.now = now
        self.present = present
    }

    public func callAsFunction() {
        guard entryDataService.dataState.data?.isEmpty == false else {
            log("Skipped asking for review because no entry is loaded")
            return
        }

        // A future date (device clock was ahead) counts as stale so it can't block prompts
        if let lastAsk = userDefaults.object(forKey: lastAskKey) as? Date,
           (0..<minInterval).contains(now().timeIntervalSince(lastAsk)) {
            log("Skipped asking for review because last ask was on \(lastAsk)")
            return
        }

        guard present() else {
            log("Skipped asking for review because the prompt can't be shown")
            return
        }
        log("Asked for review")
        userDefaults.set(now(), forKey: lastAskKey)
    }
}

extension RequestForReview {
    @usableFromInline
    static func presentReviewPrompt() -> Bool {
        #if os(iOS)
        // Not on macOS because it doesn't respect the 3-per-365-days limit
        guard !ProcessInfo.processInfo.isiOSAppOnMac,
              let scene = UIApplication.shared
                  .connectedScenes
                  .compactMap({ $0 as? UIWindowScene })
                  .first(where: { $0.activationState == .foregroundActive }) else {
            return false
        }
        AppStore.requestReview(in: scene)
        return true
        #else
        return false
        #endif
    }
}

private extension RequestForReview {
    func log(_ message: String) {
        if bundle.isQaBuild {
            logger.log(.debug, category: .ui, message)
        }
    }
}
