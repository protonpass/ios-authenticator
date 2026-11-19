//
// EntryDataServiceInsertTests.swift
// Proton Authenticator - Created on 17/11/2026.
// Copyright (c) 2026 Proton Technologies AG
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

@testable import DataLayer
import Foundation
import Models
import Testing

@Suite(.tags(.service))
@MainActor
struct EntryDataServiceInsertTests {
    let sut: EntryDataService
    let mockRepository = MockEntryRepository()

    init() {
        sut = EntryDataService(repository: mockRepository,
                               importService: MockImportingService(),
                               totpGenerator: MockTotpGenerator(),
                               totpIssuerMapper: MockTotpIssuerMapper(),
                               logger: MockLogger(),
                               reachabilityManager: MockReachabilityManager(),
                               backUpManager: MockBackUpManager(),
                               settings: MockSettingsService(),
                               keychainService: MockKeychainService(),
                               userSessionManager: MockUserSessionTooling(),
                               syncOperation: MockSyncOperationChecker())
    }

    @Test
    func `Inserting an entry sets lastInsertedEntryId to its id`() async throws {
        mockRepository.createTotpEntryResult = Entry(id: "new-id", name: "New", uri: "", period: 30,
                                                     issuer: "Issuer", secret: "ABCDEFGH", type: .totp,
                                                     note: nil)
        #expect(sut.lastInsertedEntryId == nil)

        try await sut.insertAndRefreshEntry(from: .totp(TotpParams(name: "New", secret: "ABCDEFGH",
                                                                   issuer: "Issuer", period: 30, digits: 6,
                                                                   algorithm: .sha1, note: nil)))

        #expect(sut.lastInsertedEntryId == "new-id")
        #expect(sut.dataState.data?.last?.id == "new-id")
    }

    @Test
    func `A failed insert leaves lastInsertedEntryId unchanged`() async {
        mockRepository.completeSaveError = EntryServiceTestError.failTest
        await #expect(throws: (any Error).self) {
            try await sut.insertAndRefreshEntry(from: "otpauth://totp/Test?secret=ABCDEFGH")
        }
        #expect(sut.lastInsertedEntryId == nil)
    }
}
