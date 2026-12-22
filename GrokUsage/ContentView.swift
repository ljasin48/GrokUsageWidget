import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var model: UsageAppModel
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    UsageCardView(snapshot: model.snapshot, compact: false)
                        .padding(16)
                        .background(UsageTheme.background(scheme))
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))

                    if let bot = model.snapshot.grokBotPercent {
                        Text("Grok Bot has used \(UsageFormat.wholePercent(bot))% of this week's pool.")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(UsageTheme.secondaryText(scheme))
                    }

                    Text("Included usage with your subscription. Resets weekly. Used before your credits.")
                        .font(.system(size: 13))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))

                    if model.snapshot.prepaidCents > 0 {
                        HStack {
                            Text("Extra Usage Credits")
                                .font(.system(size: 16, weight: .semibold))
                            Spacer()
                            Text(UsageFormat.dollars(cents: model.snapshot.prepaidCents))
                                .font(.system(size: 16, weight: .semibold))
                        }
                    }

                    if let login = model.login {
                        signInCard(login)
                    } else if !model.isSignedIn {
                        Button {
                            Task { await model.startSignIn() }
                        } label: {
                            Text(model.isSigningIn ? "Starting sign-in…" : "Sign in with xAI")
                                .font(.system(size: 17, weight: .semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(model.isSigningIn)
                    }

                    if let error = model.errorMessage {
                        Text(error)
                            .font(.system(size: 14))
                            .foregroundStyle(.red)
                    }

                    HStack {
                        Button("Refresh") {
                            Task { await model.refresh() }
                        }
                        .disabled(model.isRefreshing)
                        Spacer()
                        if model.isSignedIn {
                            Button("Sign Out", role: .destructive) {
                                model.signOut()
                            }
                        }
                    }
                    .font(.system(size: 16, weight: .semibold))

                    Text("Add the medium Grok Usage widget from the Home Screen. It shows the same weekly percentage, segmented bar, product split, and reset time as Settings → Usage.")
                        .font(.system(size: 13))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                }
                .padding(20)
            }
            .background(scheme == .dark ? Color.black : Color(red: 0.95, green: 0.95, blue: 0.97))
            .navigationTitle("Usage")
            .refreshable {
                await model.refresh()
            }
            .task { await model.refresh() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { await model.refresh() }
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UsageBackgroundRefresh.didRefresh)) { _ in
                model.reloadFromStore()
            }
        }
    }

    private func signInCard(_ login: DeviceLogin) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Approve this code on xAI")
                .font(.system(size: 16, weight: .semibold))
            Text(login.userCode)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .textSelection(.enabled)
            Text("The sign-in page should already be open. If it is not, open it and enter the code.")
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            HStack {
                Button("Open sign-in") {
                    Task { await UIApplication.shared.open(login.verificationURL) }
                }
                Button("Copy code") {
                    UIPasteboard.general.string = login.userCode
                }
                Button("Cancel", role: .cancel) {
                    model.cancelSignIn()
                }
            }
            .font(.system(size: 15, weight: .semibold))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(UsageTheme.background(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
