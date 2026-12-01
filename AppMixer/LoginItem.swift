import os
import ServiceManagement

/// Whether App Mixer opens when you log in. The app registers itself with `SMAppService`, so it also appears
/// (and can be turned off) under System Settings → General → Login Items.
@Observable
@MainActor
final class LoginItem {
    /// The ServiceManagement calls, swappable so tests and previews never register a real login item.
    struct Service {
        var status: @MainActor () -> SMAppService.Status
        var register: @MainActor () throws -> Void
        var unregister: @MainActor () throws -> Void
    }

    private(set) var status: SMAppService.Status
    /// Why the last change didn't take effect.
    private(set) var lastError: String?
    @ObservationIgnored private let logger = Logger(subsystem: "com.yoyokrazy.AppMixer", category: "LoginItem")
    @ObservationIgnored private let service: Service

    /// Registered, even if macOS is still holding it for approval.
    var isEnabled: Bool { status == .enabled || status == .requiresApproval }

    /// Registered, but it won't open at login until it's allowed in System Settings.
    var needsApproval: Bool { status == .requiresApproval }

    init(service: Service = LoginItem.mainApp) {
        self.service = service
        status = service.status()
    }

    /// Picks up changes made in System Settings.
    func refresh() {
        status = service.status()
    }

    func setEnabled(_ enabled: Bool) {
        var failure: (any Error)?
        do {
            if enabled { try service.register() } else { try service.unregister() }
        } catch {
            failure = error
        }
        refresh()

        // ServiceManagement also throws when there was nothing to do (already registered, already removed),
        // so an error only matters if the login item didn't end up as asked.
        guard let failure, isEnabled != enabled else {
            lastError = nil
            return
        }
        logger.error("Couldn't \(enabled ? "register" : "unregister") the login item: \(failure.localizedDescription, privacy: .public)")
        lastError = "Couldn't turn \(enabled ? "on" : "off") launch at login: \(failure.localizedDescription)"
    }

    func openSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    static let mainApp = Service(
        status: { SMAppService.mainApp.status },
        register: { try SMAppService.mainApp.register() },
        unregister: { try SMAppService.mainApp.unregister() }
    )
}

#if DEBUG
extension LoginItem {
    /// A login item that only exists in memory, for previews and snapshot tests; ServiceManagement is never called.
    static func fixture(_ status: SMAppService.Status = .notRegistered) -> LoginItem {
        let state = FixtureState(status: status)
        return LoginItem(service: Service(
            status: { state.status },
            register: { state.status = .enabled },
            unregister: { state.status = .notRegistered }
        ))
    }

    @MainActor
    private final class FixtureState {
        var status: SMAppService.Status

        init(status: SMAppService.Status) {
            self.status = status
        }
    }
}
#endif
