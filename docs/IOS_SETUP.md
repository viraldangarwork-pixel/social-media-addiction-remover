# 🍎 iOS Platform Setup Guide

## Step-by-Step Setup for FocusShield on iOS

---

## 1. iOS Limitations — Read This First

Before building for iOS, understand what is and is NOT possible with Screen Time API:

| Feature | Android | iOS | iOS Method |
|---------|---------|-----|------------|
| Detect app launch | ✅ Accessibility Service | ✅ DeviceActivityMonitor | Extension-based |
| Block app completely | ✅ Overlay + redirect | ⚠️ Partial | ManagedSettings shields |
| Custom block screen | ✅ Full custom Flutter UI | ❌ System sheet only | Apple's default shield |
| Custom shield text | N/A | ✅ Title + body only | ShieldConfiguration |
| Suppress notifications | ✅ | ❌ Not possible | No API available |
| Background monitoring | ✅ | ✅ | DeviceActivityReport extension |
| Monitor specific app usage | ✅ UsageStats | ✅ | DeviceActivitySchedule |

### The iOS Shield Reality

When iOS blocks an app via `ManagedSettings`, it shows a **system-provided sheet**:
- Grey overlay with shield icon
- Your custom title and body text (limited to 100 chars each)
- "Ask for permission" button (can be disabled)

You **cannot** overlay a Flutter widget on top of a blocked app. Apple's architecture prevents this.

---

## 2. Prerequisites

- Xcode 15.0+
- iOS 16.0+ deployment target
- Apple Developer account (paid, $99/year)
- **FamilyControls entitlement approval from Apple** (may take 1-5 business days)

---

## 3. Apply for FamilyControls Entitlement

1. Go to: https://developer.apple.com/contact/request/family-controls-distribution
2. Fill in:
   - App name: FocusShield
   - Bundle ID: com.focusshield.app
   - Use case: "Self-directed focus app that allows adults to block distracting apps during focus sessions they personally configure"
3. Wait for approval email from Apple
4. Once approved, enable in your App ID

---

## 4. Xcode Project Setup

### Enable Capabilities

1. Open `mobile/ios/Runner.xcworkspace` in Xcode
2. Select **Runner** target → **Signing & Capabilities**
3. Add these capabilities:
   - **Family Controls** (requires Apple approval)
   - **Keychain Sharing** (for flutter_secure_storage)
   - **App Groups** → `group.com.focusshield.app`

### Link Frameworks

In Runner target → **Build Phases** → **Link Binary With Libraries**:
- `FamilyControls.framework` — System (required)
- `DeviceActivity.framework` — System (required)
- `ManagedSettings.framework` — System (required)
- `ManagedSettingsUI.framework` — System (required for shield customization)

---

## 5. Create DeviceActivity Extension

The DeviceActivity monitor runs as a separate app extension, not in the main app.

### Step 5.1 — Add Extension Target

In Xcode → File → New → Target:
- Select **DeviceActivity Monitor Extension**
- Name: `FocusShieldMonitor`
- Bundle ID: `com.focusshield.app.monitor`

### Step 5.2 — Add Extension to App Group

Select `FocusShieldMonitor` target → Signing & Capabilities → App Groups:
Add: `group.com.focusshield.app`

### Step 5.3 — Monitor Implementation

`ios/FocusShieldMonitor/FocusShieldMonitorExtension.swift`:
```swift
import DeviceActivity
import ManagedSettings
import Foundation

class FocusShieldMonitorExtension: DeviceActivityMonitor {

    let store = ManagedSettingsStore()

    /// Called when a DeviceActivity interval starts (schedule active)
    override func intervalDidStart(for activity: DeviceActivity.Name) {
        super.intervalDidStart(for: activity)

        // Load blocked apps from shared App Group storage
        let blockedApps = loadBlockedApps()

        // Apply restrictions — shield all blocked apps
        store.shield.applications = blockedApps.applicationTokens
        store.shield.applicationCategories = .none

        // Customize the shield appearance
        // (This is the ONLY customization available on iOS)
        // The actual ShieldConfiguration is returned by FocusShieldShieldConfigurationExtension
    }

    /// Called when a DeviceActivity interval ends (schedule over)
    override func intervalDidEnd(for activity: DeviceActivity.Name) {
        super.intervalDidEnd(for: activity)

        // Remove all restrictions
        store.clearAllSettings()
    }

    /// Called when a DeviceActivity threshold is reached
    override func eventDidReachThreshold(
        _ event: DeviceActivity.Event.Name,
        activity: DeviceActivity.Name
    ) {
        // Can use this to warn users they're approaching limits
    }

    private func loadBlockedApps() -> [ApplicationToken] {
        // Load from shared App Group UserDefaults
        let defaults = UserDefaults(suiteName: "group.com.focusshield.app")
        guard let data = defaults?.data(forKey: "blocked_app_tokens"),
              let tokens = try? JSONDecoder().decode([ApplicationToken].self, from: data)
        else { return [] }
        return tokens
    }
}
```

---

## 6. Create Shield Configuration Extension

This extension customizes the text shown on the iOS block shield.

### Step 6.1 — Add Extension Target

File → New → Target → **Shield Configuration Extension**
- Name: `FocusShieldConfiguration`
- Bundle ID: `com.focusshield.app.configuration`

### Step 6.2 — Shield Configuration

`ios/FocusShieldConfiguration/FocusShieldConfigurationExtension.swift`:
```swift
import ManagedSettings
import ManagedSettingsUI
import UIKit

class FocusShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        // iOS only allows title, subtitle, and icon customization
        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterial,
            backgroundColor: UIColor(red: 26/255, green: 26/255, blue: 46/255, alpha: 1.0),
            icon: UIImage(systemName: "shield.fill"),
            title: ShieldConfiguration.Label(
                text: "FocusShield Active",
                color: .white
            ),
            subtitle: ShieldConfiguration.Label(
                text: "This app is blocked during your focus time. Stay focused — you've got this!",
                color: UIColor(white: 1.0, alpha: 0.7)
            ),
            primaryButtonLabel: ShieldConfiguration.Label(
                text: "I Need Access",
                color: .systemBlue
            ),
            primaryButtonBackgroundColor: UIColor(white: 1.0, alpha: 0.1)
        )
    }

    override func configuration(shielding application: Application,
                                 in category: ActivityCategory) -> ShieldConfiguration {
        return configuration(shielding: application)
    }
}
```

---

## 7. Request FamilyControls Authorization (Main App)

In the Flutter app, request Screen Time permission:

```swift
// ios/Runner/AppDelegate.swift
import FamilyControls

// In application(_:didFinishLaunchingWithOptions:)
func requestFamilyControlsAuthorization() {
    Task {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            // Permission granted — store flag
        } catch {
            // Permission denied or not available
            print("FamilyControls authorization failed: \(error)")
        }
    }
}
```

```dart
// Flutter side — call during onboarding permission step
class IOSPermissionService {
  static const _channel = MethodChannel('com.focusshield.app/ios_permissions');

  static Future<bool> requestScreenTimePermission() async {
    try {
      return await _channel.invokeMethod('requestFamilyControlsAuth');
    } catch (e) {
      return false;
    }
  }
}
```

---

## 8. Start/Stop DeviceActivity Schedule

```swift
// ios/Runner/ScreenTimeService.swift
import DeviceActivity
import Foundation

class ScreenTimeService {

    private let center = DeviceActivityCenter()

    /// Start a blocking schedule
    func startSchedule(
        name: String,
        startHour: Int, startMinute: Int,
        endHour: Int, endMinute: Int,
        days: [Int]  // 0=Sun, 1=Mon, ..., 6=Sat (iOS convention)
    ) {
        let schedule = DeviceActivitySchedule(
            intervalStart: DateComponents(hour: startHour, minute: startMinute),
            intervalEnd: DateComponents(hour: endHour, minute: endMinute),
            repeats: true
        )

        do {
            try center.startMonitoring(
                DeviceActivity.Name(name),
                during: schedule
            )
        } catch {
            print("Failed to start DeviceActivity monitoring: \(error)")
        }
    }

    /// Stop a specific schedule
    func stopSchedule(name: String) {
        center.stopMonitoring([DeviceActivity.Name(name)])
    }

    /// Stop all schedules
    func stopAllSchedules() {
        center.stopMonitoring()
    }
}
```

---

## 9. Podfile Configuration

`ios/Podfile`:
```ruby
platform :ios, '16.0'

ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

def flutter_root
  generated_xcode_build_settings_path = File.join(
    __dir__, '.flutter-plugins-dependencies'
  )
  unless File.exist?(generated_xcode_build_settings_path)
    raise "#{generated_xcode_build_settings_path} not found"
  end
  File.foreach(generated_xcode_build_settings_path) do |line|
    matches = line.match(/FLUTTER_ROOT\=(.*)/)
    return matches[1].strip if matches
  end
  raise "FLUTTER_ROOT not found"
end

require File.expand_path(File.join('packages', 'flutter_tools', 'bin', 'podhelper'),
  flutter_root)

flutter_ios_podfile_setup

target 'Runner' do
  use_frameworks!
  use_modular_headers!

  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))

  target 'RunnerTests' do
    inherit! :search_paths
  end
end

target 'FocusShieldMonitor' do
  use_frameworks!
  # DeviceActivity extension — no Flutter pods needed
end

target 'FocusShieldConfiguration' do
  use_frameworks!
  # Shield configuration extension — no Flutter pods needed
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
      config.build_settings['SWIFT_VERSION'] = '5.9'
    end
  end
end
```

---

## 10. App Store Submission Notes

### FamilyControls Entitlement Review
Apple will review your use of Screen Time API. Be prepared to:
1. Demonstrate the app is for **self-directed** focus (not surveillance)
2. Show that users explicitly enable blocking themselves
3. Prove no monitoring of other users without their knowledge/consent

### App Store Privacy Nutrition Labels
- Data Collected: User ID (Firebase), Email
- Data Used: App functionality
- Data Shared: None
- Data sold: No
- Tracking: No

### Minimum iOS Version
`16.0` — DeviceActivity and ManagedSettings require iOS 16.

---

## 11. Build for App Store

```bash
cd mobile

# Install pods
cd ios && pod install && cd ..

# Build IPA
flutter build ipa --release \
  --dart-define=API_BASE_URL=https://api.focusshield.app/api/v1

# Or open in Xcode and archive:
# Product → Archive → Distribute App → App Store Connect
```
