//
// RequestForReviewTests.swift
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
private final class PromptSpy {
    var canPresent = true
    private(set) var presentCount = 0

    func present() -> Bool {
        presentCount += 1
        return canPresent
    }
}

@MainActor
struct RequestForReviewTests {
    let entryService = MockedEntryDataService()
    let userDefaults = UserDefaults(suiteName: UUID().uuidString)!
    private let prompt = PromptSpy()

    func makeSut(now: @escaping () -> Date = Date.init) -> RequestForReview {
        RequestForReview(entryDataService: entryService,
                         logger: MockLogger(),
                         bundle: .main,
                         userDefaults: userDefaults,
                         now: now,
                         present: prompt.present)
    }

    @Test
    func `Skip asking for review when entries are not loaded yet`() {
        makeSut().execute()
        #expect(prompt.presentCount == 0)
    }

    @Test
    func `Skip asking for review when entries failed to load`() {
        entryService.dataState = .failed(CancellationError())
        makeSut().execute()
        #expect(prompt.presentCount == 0)
    }

    @Test
    func `Skip asking for review when no entries`() {
        entryService.dataState = .loaded([])
        makeSut().execute()
        #expect(prompt.presentCount == 0)
    }

    @Test
    func `Ask for review as soon as there is one entry`() {
        entryService.dataState = .loaded([.random()])
        makeSut().execute()
        #expect(prompt.presentCount == 1)
    }

    @Test
    func `Ask for review at most once per week`() {
        entryService.dataState = .loaded([.random()])
        let start = Date()
        let first = makeSut(now: { start })
        let sixDaysLater = makeSut(now: { start.addingTimeInterval(6 * 24 * 3_600) })
        let eightDaysLater = makeSut(now: { start.addingTimeInterval(8 * 24 * 3_600) })

        first.execute()
        first.execute()
        sixDaysLater.execute()
        #expect(prompt.presentCount == 1)

        eightDaysLater.execute()
        eightDaysLater.execute()
        #expect(prompt.presentCount == 2)
    }

    @Test
    func `Ask again when the prompt could not be shown`() {
        entryService.dataState = .loaded([.random()])
        let sut = makeSut()
        prompt.canPresent = false
        sut.execute()

        prompt.canPresent = true
        sut.execute()
        #expect(prompt.presentCount == 2)
    }

    @Test
    func `Ignore a last ask date in the future`() {
        entryService.dataState = .loaded([.random()])
        let start = Date()
        makeSut(now: { start.addingTimeInterval(60 * 24 * 3_600) }).execute()

        makeSut(now: { start }).execute()
        #expect(prompt.presentCount == 2)
    }
}
