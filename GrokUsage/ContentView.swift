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

                    if model.snapshot.isSignedIn || model.snapshot.isSample {
                        extraCreditsCard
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

                    if model.isSignedIn {
                        HStack {
                            Spacer()
                            Button("Sign Out", role: .destructive) {
                                model.signOut()
                            }
                        }
                        .font(.system(size: 16, weight: .semibold))
                    }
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

    private var extraCreditsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Extra Usage Credits")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(UsageTheme.primaryText(scheme))
            HStack {
                Text("Balance")
                    .font(.system(size: 16, weight: .semibold))
                Spacer()
                Text(UsageFormat.dollars(cents: model.snapshot.prepaidCents))
                    .font(.system(size: 16, weight: .semibold))
            }
            if let cap = model.snapshot.onDemandCapCents, cap > 0 {
                Divider()
                VStack(alignment: .leading, spacing: 2) {
                    Text("Monthly Spend Limit")
                        .font(.system(size: 16, weight: .semibold))
                    Text("\(UsageFormat.dollars(cents: model.snapshot.onDemandUsedCents ?? 0)) of \(UsageFormat.dollars(cents: cap)) monthly limit")
                        .font(.system(size: 13))
                        .foregroundStyle(UsageTheme.secondaryText(scheme))
                }
            }
            Text("Used once you hit your weekly included limit.")
                .font(.system(size: 13))
                .foregroundStyle(UsageTheme.secondaryText(scheme))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(UsageTheme.background(scheme))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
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
