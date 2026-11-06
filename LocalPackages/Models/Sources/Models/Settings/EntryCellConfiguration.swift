//
// EntryCellConfiguration.swift
// Proton Authenticator - Created on 19/03/2025.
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

import Foundation

public struct EntryCellConfiguration: Equatable, Hashable {
    public let hideEntryCode: Bool
    public let digitStyle: DigitStyle
    public let animateCodeChange: Bool
    /// Only meaningful with `hideEntryCode`: first tap shows the codes, second tap copies.
    public let tapToRevealCode: Bool

    public init(hideEntryCode: Bool, digitStyle: DigitStyle, animateCodeChange: Bool, tapToRevealCode: Bool) {
        self.hideEntryCode = hideEntryCode
        self.digitStyle = digitStyle
        self.animateCodeChange = animateCodeChange
        self.tapToRevealCode = tapToRevealCode
    }

    public static var `default`: Self {
        Self(hideEntryCode: true, digitStyle: .plain, animateCodeChange: true, tapToRevealCode: false)
    }
}
