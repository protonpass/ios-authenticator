//
// CheckAskForReview.swift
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

/// Return `true` if appropriate to ask for review, `false` otherwise
public protocol CheckAskForReviewUseCase: Sendable {
    func execute() async -> Bool
}

public extension CheckAskForReviewUseCase {
    func callAsFunction() async -> Bool {
        await execute()
    }
}

public final class CheckAskForReview: CheckAskForReviewUseCase {
    private let entryDataService: any EntryDataServiceProtocol
    private let logger: any LoggerProtocol
    private let bundle: Bundle
    private let userDefaults: UserDefaults
    private let now: @Sendable () -> Date

    private let lastAskKey = "lastAskForReviewDate"
    /// Some iOS versions ignore Apple's 3-per-365-days limit and show the prompt every time,
    /// so we delay with a min interval before prompting to workaround this
    private let minInterval: TimeInterval = 7 * 24 * 60 * 60

    public init(entryDataService: any EntryDataServiceProtocol,
                logger: any LoggerProtocol,
                bundle: Bundle,
                userDefaults: UserDefaults,
                now: @escaping @Sendable () -> Date = Date.init) {
        self.entryDataService = entryDataService
        self.logger = logger
        self.bundle = bundle
        self.userDefaults = userDefaults
        self.now = now
    }

    public func execute() async -> Bool {
        if bundle.isQaBuild {
            logger.log(.debug, category: .ui, "Checking if should ask for review")
        }

        guard await entryDataService.dataState.data?.isEmpty == false else {
            if bundle.isQaBuild {
                logger.log(.debug, category: .ui, "Skipped asking for review because no entry is loaded")
            }
            return false
        }

        let currentDate = now()
        if let lastAsk = userDefaults.object(forKey: lastAskKey) as? Date,
           currentDate.timeIntervalSince(lastAsk) < minInterval {
            if bundle.isQaBuild {
                logger.log(.debug, category: .ui, "Skipped asking for review because last ask was on \(lastAsk)")
            }
            return false
        }

        if bundle.isQaBuild {
            logger.log(.debug, category: .ui, "Eligible for asking for review")
        }
        userDefaults.set(currentDate, forKey: lastAskKey)
        return true
    }
}
