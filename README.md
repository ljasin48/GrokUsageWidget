# Grok Usage

iPhone app and medium Home Screen widget that show weekly Grok usage the way the Grok app does in Settings → Usage: percent used, a segmented bar, the product breakdown, and the reset time. Grok Bot appears in that breakdown when the account reports it.

## Open in Xcode

1. Open `GrokUsage.xcodeproj` on a Mac with Xcode 27.
2. Select the **GrokUsage** target, set your Team, and confirm these capabilities on both the app and the widget:
   - App Group `group.com.ljasin.GrokUsage`
   - Keychain Sharing group `com.ljasin.GrokUsage`
3. Run on an iPhone or the simulator (iOS 17 or later).
4. Tap **Sign in with xAI**, approve the code on the xAI page, and return to the app.
5. On the Home Screen, add **Grok Usage**. The widget is medium only.

Until you sign in, the app and widget show labeled sample data.

## Data

Sign-in uses xAI's device authorization page. The token stays in the Keychain and is shared with the widget. Usage is read from the same weekly credits figures the Grok CLI uses for `/usage`. That billing response is not a published docs.x.ai API, so the fields can change.

Pull down on the Usage screen to refresh. The app also refreshes when it opens or returns to the foreground, and it schedules a background refresh about once an hour when iOS allows. The widget refreshes on its own when iOS allows. Background App Refresh must be on for Grok Usage in Settings.

## Install on a device

This repository does not include signing certificates. On a Mac:

```bash
xcodebuild -project GrokUsage.xcodeproj -scheme GrokUsage -destination 'generic/platform=iOS' -allowProvisioningUpdates
```

Then install from Xcode onto the paired iPhone.
