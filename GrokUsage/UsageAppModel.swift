import Foundation
import SwiftUI
import UIKit

@MainActor
final class UsageAppModel: ObservableObject {
    @Published var snapshot: UsageSnapshot
    @Published var login: DeviceLogin?
    @Published var isSigningIn = false
    @Published var isRefreshing = false
    @Published var errorMessage: String?

    private var pollTask: Task<Void, Never>?

    init() {
        if KeychainStore.isSignedIn {
            snapshot = UsageStore.load() ?? .signedOut
        } else {
            snapshot = SampleUsage.snapshot()
        }
    }

    var isSignedIn: Bool { KeychainStore.isSignedIn }

    func refresh() async {
        isRefreshing = true
        defer { isRefreshing = false }
        snapshot = await UsageRefresh.refresh()
        if snapshot.isSignedIn, snapshot.statusMessage == nil {
            errorMessage = nil
        }
    }

    func reloadFromStore() {
        if KeychainStore.isSignedIn {
            snapshot = UsageStore.load() ?? snapshot
        } else {
            snapshot = SampleUsage.snapshot()
        }
    }

    func startSignIn() async {
        errorMessage = nil
        isSigningIn = true
        do {
            let started = try await XAIAuth.startDeviceLogin()
            login = started
            await UIApplication.shared.open(started.verificationURL)
            pollTask?.cancel()
            pollTask = Task { [weak self] in
                await self?.finishSignIn(started)
            }
        } catch {
            isSigningIn = false
            errorMessage = error.localizedDescription
        }
    }

    func cancelSignIn() {
        pollTask?.cancel()
        pollTask = nil
        login = nil
        isSigningIn = false
    }

    func signOut() {
        cancelSignIn()
        KeychainStore.clear()
        UsageStore.clear()
        snapshot = SampleUsage.snapshot()
        errorMessage = nil
    }

    private func finishSignIn(_ started: DeviceLogin) async {
        do {
            let tokens = try await XAIAuth.waitForDeviceLogin(started)
            try KeychainStore.save(tokens)
            login = nil
            isSigningIn = false
            await refresh()
        } catch is CancellationError {
            isSigningIn = false
        } catch {
            login = nil
            isSigningIn = false
            errorMessage = error.localizedDescription
        }
    }
}
