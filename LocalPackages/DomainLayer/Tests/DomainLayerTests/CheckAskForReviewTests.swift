//
// CheckAskForReviewTests.swift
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
import DomainLayer
import Foundation
import Testing

@MainActor
struct CheckAskForReviewTests {
    let entryService: MockedEntryDataService
    let userDefaults: UserDefaults
    let sut: any CheckAskForReviewUseCase

    init() {
        entryService = .init()
        userDefaults = UserDefaults(suiteName: UUID().uuidString)!
        sut = Self.makeSut(entryService: entryService, userDefaults: userDefaults, now: Date.init)
    }

    static func makeSut(entryService: MockedEntryDataService,
                        userDefaults: UserDefaults,
                        now: @escaping @Sendable () -> Date) -> any CheckAskForReviewUseCase {
        CheckAskForReview(entryDataService: entryService,
                          logger: MockLogger(),
                          bundle: .main,
                          userDefaults: userDefaults,
                          now: now)
    }

    @Test
    func `Skip asking for review when entries are not loaded yet`() async {
        let shouldAskForReview = await sut.execute()
        #expect(!shouldAskForReview)
    }

    @Test
    func `Skip asking for review when entries failed to load`() async {
        entryService.dataState = .failed(CancellationError())
        let shouldAskForReview = await sut.execute()
        #expect(!shouldAskForReview)
    }

    @Test
    func `Skip asking for review when no entries`() async {
        entryService.dataState = .loaded([])
        let shouldAskForReview = await sut.execute()
        #expect(!shouldAskForReview)
    }

    @Test
    func `Ask for review as soon as there is one entry`() async {
        entryService.dataState = .loaded([.random()])
        let shouldAskForReview = await sut.execute()
        #expect(shouldAskForReview)
    }

    @Test
    func `Ask for review at most once per week`() async {
        entryService.dataState = .loaded([.random()])
        let start = Date()
        let sixDaysLater = Self.makeSut(entryService: entryService,
                                        userDefaults: userDefaults,
                                        now: { start.addingTimeInterval(6 * 24 * 3_600) })
        let eightDaysLater = Self.makeSut(entryService: entryService,
                                          userDefaults: userDefaults,
                                          now: { start.addingTimeInterval(8 * 24 * 3_600) })
        let first = Self.makeSut(entryService: entryService, userDefaults: userDefaults, now: { start })

        #expect(await first.execute())
        #expect(await !first.execute())
        #expect(await !sixDaysLater.execute())
        #expect(await eightDaysLater.execute())
        #expect(await !eightDaysLater.execute())
    }
}
