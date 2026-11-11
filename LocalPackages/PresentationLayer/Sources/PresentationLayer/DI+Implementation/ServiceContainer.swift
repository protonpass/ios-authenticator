//
// ServiceContainer.swift
// Proton Authenticator - Created on 11/02/2025.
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

import CommonUtilities
import DataLayer
import FactoryKit
import SwiftUI

public final class ServiceContainer: SharedContainer, AutoRegistering {
    public static let shared = ServiceContainer()
    public let manager = ContainerManager()

    public func autoRegister() {
        manager.defaultScope = .singleton
    }
}

@MainActor
private extension ServiceContainer {
    var logger: any LoggerProtocol {
        ToolsContainer.shared.logManager()
    }

    var entryRepository: any EntryRepositoryProtocol {
        RepositoryContainer.shared.entryRepository()
    }
}

@MainActor
public extension ServiceContainer {
    var settingsService: Factory<any SettingsServicing> {
        self { SettingsService(store: kSharedUserDefaults) }
    }

    var entryDataService: Factory<any EntryDataServiceProtocol> {
        self { EntryDataService(repository: self.entryRepository,
                                importService: self.importService(),
                                totpGenerator: ToolsContainer.shared.totpGenerator(),
                                totpIssuerMapper: ToolsContainer.shared.totpIssuerMapper(),
                                logger: self.logger,
                                reachabilityManager: ToolsContainer.shared.reachabilityManager(),
                                backUpManager: self.backUpManager(),
                                settings: self.settingsService(),
                                keychainService: self.keychainService(),
                                userSessionManager: self.userSessionManager())
        }
    }

    var encryptionService: Factory<any EncryptionServicing> {
        self { EncryptionService(keysProvider: self.keysManager(),
                                 logger: self.logger)
        }
    }

    var keychainService: Factory<any KeychainServicing> {
        self { KeychainService(service: AppConstants.service,
                               accessGroup: AppConstants.keychainGroup,
                               logger: self.logger)
        }
    }

    var deepLinkService: Factory<any DeepLinkServicing> {
        self { DeepLinkService(service: self.entryDataService(),
                               alertService: self.alertService())
        }
    }

    var alertService: Factory<any AlertServiceProtocol> {
        self { AlertService() }
    }

    var importService: Factory<any ImportingServicing> {
        self { ImportingService(logger: self.logger) }
    }

    var authenticationService: Factory<any AuthenticationServicing> {
        self { AuthenticationService(keychain: self.keychainService(),
                                     logger: self.logger)
        }
    }

    var userSessionManager: Factory<any UserSessionTooling> {
        self {
            UserSessionManager(configuration:
                APIManagerConfiguration(appVersion: ToolsContainer.shared.appVersion(),
                                        doh: ToolsContainer.shared.doh()),
                keychain: self.keychainService(),
                encryptionService: self.encryptionService(),
                userDataProvider: RepositoryContainer.shared.userDataSource(),
                logger: self.logger)
        }
    }

    var keysManager: Factory<any KeysProvider> {
        self {
            KeysManager(keychain: self.keychainService())
        }
    }

    var localDataManager: Factory<any LocalDataManagerProtocol> {
        self { LocalDataManager(settingsService: self.settingsService()) }
    }

    var backUpManager: Factory<any BackUpServicing> {
        self { BackUpManager(keychainService: self.keychainService(),
                             settingsService: self.settingsService(),
                             logger: self.logger)
        }
    }

    var iosToWatchCommunicationManager: Factory<IOSToWatchCommunicationManager> {
        self { IOSToWatchCommunicationManager(entryDataService: self.entryDataService(),
                                              logger: self.logger)
        }
    }

    var cameraManager: Factory<any CameraManagerProtocol> {
        self { CameraManager() }
    }

    var inAppMessagingService: Factory<any InAppMessagingServicing> {
        self { InAppMessagingService(store: ToolsContainer.shared.userDefaultsPersistence()) }
    }
}
