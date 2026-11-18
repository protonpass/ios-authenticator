# AGENTS.md

This file provides guidance to AI coding agents when working with code in this repository.

## Detailed Documentation

Auto-generated architecture docs for all packages, extensions, and DI containers:

@docs/claude/README.md

Regenerate after structural changes: `./scripts/generate-claude-docs.sh`
Docs auto-update on commit via pre-commit hook when Swift files change.

## Project Overview

Proton Authenticator — a multi-platform TOTP/HOTP authenticator app (iOS primary, plus macOS, watchOS, visionOS). Built with SwiftUI, Swift 6.2, and Clean Architecture via local Swift packages. Integrates with Proton's ecosystem (Proton Pass, encryption, API backend) and supports iCloud sync.

## Build & Run

Open `Authenticator.xcodeproj` in Xcode 26+ (packages use swift-tools-version 6.2). The app targets iOS 17+.

```bash
# Run unit tests via fastlane (scheme: Authenticator, test plan: Authenticator,
# device: UNIT_TEST_DEVICE in fastlane/Fastfile — currently iPhone 17 Pro Max)
fastlane unit_test

# Or via xcodebuild directly. The flag is -testPlan (camelCase), and the destination
# must name an installed simulator — check with `xcrun simctl list devices available`.
xcodebuild test -project Authenticator.xcodeproj -scheme Authenticator -testPlan Authenticator -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -skipPackagePluginValidation -skipMacroValidation

# Test one local package: `swift test` fails (DataLayer imports UIKit), so use its scheme on a simulator
xcodebuild test -scheme DataLayer -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -only-testing:DataLayerTests/<Suite> -skipPackagePluginValidation -skipMacroValidation

# Download Rust binary framework (needed before building)
scripts/public/download_rust_package.sh
```

## Linting & Formatting

Pre-commit hooks run SwiftLint and SwiftFormat automatically (`pre-commit install --hook-type pre-commit`).

```bash
# Lint
swiftlint --quiet --strict --config .swiftlint.yml

# Format check / auto-format
swiftformat --lint .
swiftformat .

# Detect unused code. All config lives in .periphery.yml (project, scheme, index_exclude,
# strict) — pass no flags and it is picked up automatically. clean_build: true means this
# builds the project itself: no prior build needed, but it is the slow path.
# Gotcha: clean_build first does `rm -rf ~/Library/Caches/com.github.peripheryapp/...`,
# which aborts with "Directory not empty" if a .DS_Store gets recreated in there mid-delete
# (Finder/Spotlight). Delete that cache directory and re-run.
periphery scan

# Faster variant: reuse an existing build's index store instead of rebuilding. --skip-build
# fails with "index store path does not exist" unless that build already ran and the path
# matches its derived data. Build it yourself, or run `fastlane unit_test` first (it uses
# DERIVED_DATA_PATH = fastlane/tmp/DerivedData, set in fastlane/Fastfile):
xcodebuild build-for-testing -project Authenticator.xcodeproj -scheme Authenticator \
  -destination 'generic/platform=iOS' -derivedDataPath fastlane/tmp/DerivedData \
  -skipPackagePluginValidation -skipMacroValidation
periphery scan --skip-build --index-store-path fastlane/tmp/DerivedData/Index.noindex/DataStore
```

Key lint rules: line length 120 warn / 200 error, file length 700/1200, type body 300/400, function body 100/200. SwiftFormat uses 115 max width, Swift 6.2, indent 4.

## Architecture

Clean Architecture with 6 local Swift packages under `LocalPackages/`. See [architecture overview](docs/claude/architecture-overview.md) for full dependency graph and package summary.

```
PresentationLayer (Views, ViewModels, Router, DI containers)
       ↓
DomainLayer (Use Cases)
       ↓
DataLayer (Repository/Service protocols and implementations, Networking, Persistence)
       ↓
Models (Pure value types: Entry, Code, TotpParams, etc.)
CommonUtilities (Cross-cutting extensions)
AuthenticatorRustCore (Rust FFI binary framework — TOTP/HOTP generation, encryption)
```

**Dependency flow is strictly top-down.** PresentationLayer depends on DomainLayer, which depends on DataLayer, which depends on Models. CommonUtilities is available to all layers.

For detailed public API, source structure, and dependencies of each package, see:
- [Models](docs/claude/packages/models.md) — pure value types, SwiftData entities
- [CommonUtilities](docs/claude/packages/commonutilities.md) — shared extensions, constants
- [AuthenticatorRustCore](docs/claude/packages/authenticatorrustcore.md) — Rust FFI for TOTP/encryption
- [DataLayer](docs/claude/packages/datalayer.md) — repositories, services, networking
- [DomainLayer](docs/claude/packages/domainlayer.md) — use cases, business logic
- [PresentationLayer](docs/claude/packages/presentationlayer.md) — SwiftUI views, ViewModels, DI

`import Macro` (Swift compiler macros) comes from the external [swift-macro](https://github.com/protonpass/swift-macro) package, not from `LocalPackages/`.

### Dependency Injection

Uses [Factory](https://github.com/hmlongco/Factory) with five DI containers in `PresentationLayer/DI+Implementation/`. See [DI containers reference](docs/claude/di-containers.md) for all registrations.

- `ServiceContainer` — services (settings, authentication, entry data, keychain, etc.)
- `RepositoryContainer` — repository implementations
- `UseCaseContainer` — use cases/interactors
- `ToolsContainer` — tools (TOTP generator, backup manager, haptics, etc.)
- `ViewModelContainer` — shared view models (`entriesViewModel`)

Resolve with `private let settingsService = dependency(\ServiceContainer.settingsService)` by default. It resolves when the owner is created, and `@Observable` doesn't track `let` properties, so no `@ObservationIgnored` is needed.

Use `@LazyInjected` only when resolving at init is wrong: it would create a resolution cycle, the dependency isn't valid yet when the owner is created, or it is expensive and only used on some code paths. In an `@Observable` class, mark it `@ObservationIgnored`. Existing `@LazyInjected` uses stay as they are unless the task is to convert them.

### Key Patterns

- **Protocol-first**: Services and repositories are protocol + implementation pairs in DataLayer; use cases are protocol + implementation pairs in DomainLayer
- **MVVM in SwiftUI**: ViewModels are `@Observable @MainActor` classes
- **Swift 6 concurrency**: `@MainActor`, `Sendable`, `async/await` throughout; `@preconcurrency` where bridging is needed
- **SwiftData** for local persistence, **Keychain** for secrets
- **Proton API** for remote sync (entries, keys, encryption)
- **Swift Testing** for tests (`@Test`, `#expect`). Name new tests with a raw identifier and a bare `@Test`: ``@Test func `Inserting an entry sets lastInsertedEntryId to its id`()``, not `@Test("...") func camelCaseName()`

## App Targets & Extensions

- **Authenticator** — main iOS app ([details](docs/claude/extensions/authenticator.md))
- **Autofill** — iOS autofill extension ([details](docs/claude/extensions/autofill.md))
- **AutofillMacos** — macOS autofill extension ([details](docs/claude/extensions/autofillmacos.md))
- **WatchAuthenticator Watch App** — watchOS app ([details](docs/claude/extensions/watchauthenticator-watch-app.md))
- **Watch Widget** — watchOS complications ([details](docs/claude/extensions/watch-widget.md))

## Custom SwiftLint Rules

The project enforces custom rules (defined in `.swiftlint.yml`):
- Use `#Preview` macro, not `PreviewProvider`
- Use `foregroundStyle` not deprecated `foregroundColor`
- Use `.contentShape(.rectangle)` not `.contentShape(Rectangle())`
- Avoid `AnyView`, optional self (`self?.`), explicit `.font(.body)`, `.fontWeight(.regular)`
- Use `nilIfEmpty` computed property instead of `.isEmpty ? nil`
- Use `.dropFirst()` not `.dropFirst(1)`

## CI

GitLab CI (`.gitlab-ci.yml`). Stages: `i18n`, `misc`, `check`, `scan`, `test:unit`, `cleanup` (`securityscan` is commented out). SwiftLint and SwiftFormat run as the `check:lint` / `check:formater` jobs; the unused-code scan is a script step in `test:unit:full`, not its own stage. Localization via Crowdin.

## License

GNU GPL v3+. Add the GPL header (copy from a neighbouring file) to new source files.
