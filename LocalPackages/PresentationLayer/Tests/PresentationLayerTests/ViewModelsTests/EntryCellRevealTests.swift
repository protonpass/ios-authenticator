//
// EntryCellRevealTests.swift
// Proton Authenticator - Created on 05/11/2026.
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
//

import Foundation
import Models
@testable import PresentationLayer
import Testing

@Suite("Entry cell two-step tap with hidden codes")
@MainActor
struct EntryCellRevealTests {
    private let entry: EntryUiModel = {
        let entry = Entry(id: "1",
                          name: "alice",
                          uri: "otpauth://totp/alice?secret=ABCDEFGH",
                          period: 30,
                          issuer: "GitHub",
                          secret: "ABCDEFGH",
                          type: .totp,
                          note: nil)
        let orderedEntry = OrderedEntry(entry: entry,
                                        keyId: nil,
                                        remoteId: nil,
                                        order: 0,
                                        modifiedTime: 0,
                                        revision: 0,
                                        contentFormatVersion: 1)
        return EntryUiModel(orderedEntry: orderedEntry,
                            code: Code(current: "123456", next: "654321", entry: entry),
                            issuerInfo: nil)
    }()

    private func config(hidden: Bool, tapToReveal: Bool = true) -> EntryCellConfiguration {
        .init(hideEntryCode: hidden, digitStyle: .plain, animateCodeChange: false, tapToRevealCode: tapToReveal)
    }

    @Test("Hidden codes: tap reveals instead of copying")
    func hiddenTapReveals() {
        let config = config(hidden: true)
        #expect(config.tapAction(.copyCurrentCode(entry)) == .reveal(entry))
        #expect(config.tapAction(.copyNextCode(entry)) == .reveal(entry))
    }

    @Test("Revealed entry: tap copies and codes are shown")
    func revealedTapCopies() {
        let config = config(hidden: true).revealing(true)
        #expect(config.tapAction(.copyCurrentCode(entry)) == .copyCurrentCode(entry))
        #expect(config.tapAction(.copyNextCode(entry)) == .copyNextCode(entry))
        #expect(entry.code.displayedCode(for: .current, config: config) == "123\u{2009}456")
    }

    @Test("Other entries stay hidden")
    func notRevealedStaysHidden() {
        let config = config(hidden: true).revealing(false)
        #expect(entry.code.displayedCode(for: .current, config: config) == "•••\u{2009}•••")
    }

    @Test("Codes not hidden: tap copies directly")
    func visibleTapCopies() {
        #expect(config(hidden: false).tapAction(.copyCurrentCode(entry)) == .copyCurrentCode(entry))
    }

    @Test("Hidden codes without tap to reveal: tap copies directly")
    func hiddenWithoutTapToRevealCopies() {
        let config = config(hidden: true, tapToReveal: false)
        #expect(config.tapAction(.copyCurrentCode(entry)) == .copyCurrentCode(entry))
        #expect(config.tapAction(.copyNextCode(entry)) == .copyNextCode(entry))
    }
}
