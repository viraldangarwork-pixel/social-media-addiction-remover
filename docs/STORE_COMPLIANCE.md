# 📱 App Store Compliance Guide

## Google Play Store & Apple App Store Requirements for FocusShield

---

## Google Play Store

### 1. Accessibility Service Compliance

**Policy:** Apps may only use the Accessibility API when the core functionality requires it.

**FocusShield's justification:**
> FocusShield uses the Accessibility Service ONLY to detect when users open apps
> they have chosen to block, and display a focus reminder screen. The service does
> NOT read screen content (canRetrieveWindowContent=false), monitor keystrokes,
> or collect any user data.

**Required actions:**
1. Complete the **Accessibility Service Declaration** in Google Play Console
2. Record a **video demonstration** showing only blocking behavior
3. Submit the declaration form at: Play Console → Policy → App content → Accessibility Declaration

**Violation checklist (ensure you do NOT do these):**
- ❌ Using accessibility to read screen content
- ❌ Using accessibility to monitor text input
- ❌ Using accessibility for user activity tracking
- ❌ Using accessibility without clearly disclosing the feature

### 2. Data Safety Section

Fill this accurately in Play Console → Policy → Data safety:

| Data Type | Collected | Shared | Required | Encrypted |
|-----------|-----------|--------|----------|-----------|
| Email address | Yes | No | Yes (auth) | Yes (TLS) |
| User ID | Yes | No | Yes | Yes |
| App activity | No | No | No | N/A |
| Device ID | No | No | No | N/A |
| Crash logs | No | No | No | N/A |

### 3. Permission Justifications (for review)

| Permission | Justification |
|-----------|---------------|
| FOREGROUND_SERVICE | Required to show persistent notification that blocking is active |
| RECEIVE_BOOT_COMPLETED | Restart blocking service after device reboot |
| PACKAGE_USAGE_STATS | Detect when blocked apps are in foreground |
| BIND_ACCESSIBILITY_SERVICE | Detect app switches to show blocking screen |
| BIND_NOTIFICATION_LISTENER_SERVICE | Suppress notifications from blocked apps |
| REQUEST_IGNORE_BATTERY_OPTIMIZATIONS | Ensure reliable background blocking |

### 4. Store Listing Requirements

**Privacy Policy URL:** Required. Must cover:
- Data collected and why
- Data retention policy
- User rights (access, deletion)
- Contact information

**Content Rating:** Everyone (no mature content)

---

## Apple App Store

### 1. FamilyControls Entitlement

**Before submitting to App Store, you must:**

1. Get FamilyControls entitlement approved (apply separately from submission)
2. Entitlement review team may ask for:
   - Detailed description of use case
   - Confirmation that users control their own blocking (not parental surveillance)
   - Demo video

**Key requirement from Apple:**
> FamilyControls must be used for apps that allow users to manage their OWN screen time,
> not to monitor others without their knowledge. FocusShield V1 is self-directed, which satisfies this.

### 2. App Review Notes Template

Include this in your App Review Information when submitting:

```
FocusShield is a self-directed digital wellness app. Key points for reviewers:

1. SCREEN TIME API: We use FamilyControls + DeviceActivity + ManagedSettings
   to block apps that users explicitly select themselves. No monitoring of
   other users occurs.

2. BIOMETRICS: Used only for app authentication. Justification in NSFaceIDUsageDescription.

3. NO BACKGROUND AUDIO: App has no background modes beyond DeviceActivity extension.

4. ENTITLEMENT STATUS: FamilyControls entitlement has been [approved/pending].
   Reference ID: [your-reference-id]

Test account: [test@example.com] / [password]
(Or: No login required for initial onboarding screens)
```

### 3. Privacy Nutrition Labels

Required for App Store:

**Data Not Collected** (select all that apply):
- Health & Fitness
- Financial Info
- Location
- Sensitive Info
- Contacts
- Browsing History
- Search History

**Data Linked to You (Collected):**
- Contact Info → Email Address → Used for: Account Management

**Tracking:**
- No tracking of users across apps/websites

### 4. App Store Metadata Requirements

| Field | Value |
|-------|-------|
| Age Rating | 4+ |
| Category | Primary: Productivity, Secondary: Health & Fitness |
| Privacy Policy URL | Required (your URL) |
| Support URL | Required |

### 5. iOS App Limitations Disclosure

Be transparent with users about iOS limitations:

**In app description:**
> iOS version uses Apple's Screen Time API to manage app access during focus time.
> Due to iOS privacy architecture, FocusShield cannot display a fully custom
> blocking screen — instead, Apple's system shield is shown. This is a feature
> of iOS, not a limitation of FocusShield.

---

## Universal Requirements (Both Stores)

### Privacy Policy Must Include:

```markdown
# FocusShield Privacy Policy

## Data We Collect
- Email address (from Google Sign-In, for account creation)
- Focus session statistics (stored on your device)

## Data We Don't Collect
- App usage content
- Screen content
- Location
- Contacts
- Any personal data beyond email for authentication

## Data Storage
- Authentication data: Encrypted on device (Keychain/Keystore) + our secure servers
- Focus statistics: Stored on your device only

## Third-Party Services
- Firebase Authentication (Google) — for sign-in only
- See Firebase's Privacy Policy: https://firebase.google.com/support/privacy

## Your Rights (GDPR)
- Access: Contact us at support@focusshield.app
- Deletion: Use "Delete Account" in Settings — removes all data
- Portability: Export your data from Settings

## Contact
support@focusshield.app
```

---

## Launch Checklist

### Before Submitting to Either Store:
- [ ] Privacy policy live at a public URL
- [ ] Support email set up
- [ ] Screenshots for all required device sizes
- [ ] App icon at all required sizes
- [ ] Store description written (no misleading claims)
- [ ] All permissions justified

### Play Store Specific:
- [ ] Data safety form completed
- [ ] Accessibility service declaration submitted
- [ ] Content rating questionnaire completed
- [ ] Target audience declared

### App Store Specific:
- [ ] FamilyControls entitlement approved
- [ ] App Review notes written
- [ ] Privacy nutrition labels filled
- [ ] Age rating questionnaire completed
- [ ] Export compliance answered (no encryption beyond standard HTTPS)
