import Foundation
import ServiceManagement
import Testing

@Suite("LoginItem")
@MainActor
struct LoginItemTests {
    let denied = NSError(domain: NSOSStatusErrorDomain, code: 1, userInfo: [NSLocalizedDescriptionKey: "Operation not permitted"])

    @Test(arguments: [
        (SMAppService.Status.enabled, true),
        (.requiresApproval, true),
        (.notRegistered, false),
        (.notFound, false),
    ])
    func startsFromTheSystemState(status: SMAppService.Status, enabled: Bool) {
        let fake = FakeLoginService()
        fake.status = status
        let item = LoginItem(service: fake.service)

        #expect(item.isEnabled == enabled)
        #expect(item.needsApproval == (status == .requiresApproval))
        #expect(fake.calls.isEmpty, "reading the state must not change it")
    }

    @Test func turningOnRegistersAndTurningOffUnregisters() {
        let fake = FakeLoginService()
        let item = LoginItem(service: fake.service)

        item.setEnabled(true)
        #expect(item.isEnabled)
        #expect(fake.calls == ["register"])

        item.setEnabled(false)
        #expect(!item.isEnabled)
        #expect(fake.calls == ["register", "unregister"])
        #expect(item.lastError == nil)
    }

    @Test func aFailedChangeIsReportedUntilOneSucceeds() throws {
        let fake = FakeLoginService()
        fake.error = denied
        let item = LoginItem(service: fake.service)

        item.setEnabled(true)
        #expect(!item.isEnabled)
        #expect(try #require(item.lastError).contains("Operation not permitted"))

        fake.error = nil
        item.setEnabled(true)
        #expect(item.isEnabled)
        #expect(item.lastError == nil)
    }

    @Test func aFailedTurnOffLeavesItOn() {
        let fake = FakeLoginService()
        fake.status = .enabled
        fake.error = denied
        let item = LoginItem(service: fake.service)

        item.setEnabled(false)

        #expect(item.isEnabled)
        #expect(item.lastError != nil)
    }

    /// ServiceManagement throws for "already registered" too; that isn't a failure.
    @Test func anErrorIsIgnoredWhenTheLoginItemEndedUpAsAsked() {
        let fake = FakeLoginService()
        let item = LoginItem(service: fake.service)
        // Registered behind the model's back, e.g. by another copy of the app.
        fake.status = .enabled
        fake.error = denied

        item.setEnabled(true)

        #expect(item.isEnabled)
        #expect(item.lastError == nil)
    }

    @Test func aLoginItemHeldForApprovalCountsAsOn() {
        let fake = FakeLoginService()
        fake.statusAfterRegister = .requiresApproval
        let item = LoginItem(service: fake.service)

        item.setEnabled(true)

        #expect(item.isEnabled)
        #expect(item.needsApproval)
        #expect(item.lastError == nil)
    }

    @Test func refreshPicksUpChangesMadeInSystemSettings() {
        let fake = FakeLoginService()
        fake.status = .enabled
        let item = LoginItem(service: fake.service)

        fake.status = .notRegistered
        #expect(item.isEnabled, "the state is only read on refresh")
        item.refresh()

        #expect(!item.isEnabled)
        #expect(fake.calls.isEmpty)
    }

    @Test func fixtureOnlyChangesItsOwnState() {
        let item = LoginItem.fixture()
        #expect(!item.isEnabled)

        item.setEnabled(true)
        #expect(item.isEnabled)
        #expect(!LoginItem.fixture().isEnabled)

        item.setEnabled(false)
        #expect(!item.isEnabled)
    }
}
