# MDM settings for login banner and session lock

Required endpoint settings for CMMC Level 2 requirements **3.1.9** (system use notification), **3.1.10** (session lock), and the related NIST SP 800-53 controls **AC-8** (System Use Notification) and **AC-11** (Device Lock). Neither Google Workspace sign-in nor AWS IAM Identity Center can show a customer notice or lock the user's screen, so these controls are met on **managed endpoints** through mobile device management (MDM).

The access control policy (statement 7 for 3.1.9 and statement 16 for 3.1.10 and 3.1.11) records the values; this document is the technical checklist for MDM profiles. Evidence is the MDM policy export, compliance report, and dated screenshots.

## System use notification (3.1.9, AC-8)

Counsel approves one banner text for the enclave. Use the same text on every managed platform. The user must **acknowledge** the notice before the session proceeds (not a passive splash screen only).

| Platform | MDM setting | Expected value |
|---|---|---|
| **Windows** | Intune Settings Catalog or Configuration profile: **Interactive logon: Message text for users attempting to log on** (`LegalNoticeText`) and **Message title** (`LegalNoticeCaption`); or equivalent GPO via MDM | Approved banner text; user must click OK or equivalent before desktop load |
| **macOS** | Configuration profile: **Login Window** > **Banner** (`com.apple.loginwindow` `Banner` / `LoginwindowText`) | Approved banner text at the login window; user proceeds only after acknowledging |
| **iOS** | MDM restrictions do not replace a full banner at device unlock; show the notice on **first unlock after enrollment** using a managed app workflow or a mandatory configuration profile that presents the text and requires acknowledgment on first launch of Workspace or a company portal app | Same approved text; acknowledgment recorded (MDM command log or compliance policy) |
| **Android** | Work profile or fully managed device: **company-owned** enrollment with a **custom terms** or **compliance** step on enrollment, or a managed app that blocks access until the user accepts the notice | Same approved text; acceptance tied to the managed profile |

**Evidence:** MDM profile definition, deployment assignment to all enclave devices, and a screenshot or export showing the banner on at least one device per platform class you use (laptop, phone).

## Session lock (3.1.10, AC-11)

Lock after **15 minutes or less** of inactivity. Unlock must **require re-authentication** (password, PIN, or biometrics per policy, not swipe alone). The lock screen must **conceal** information (pattern-hiding display): no notification content or sensitive widgets visible on the lock screen.

| Platform | MDM setting | Expected value |
|---|---|---|
| **Windows** | **Max Inactivity Time Device Lock** (`maxInactivityTimeDeviceLock`) or GPO **Screen saver timeout** plus **Require password on wakeup**; BitLocker or equivalent full-disk encryption on | Lock at **900 seconds (15 minutes) or less**; password or Windows Hello to unlock; lock screen shows no sensitive toasts |
| **macOS** | **Passcode** or **Restrictions** profile: **Ask for password** after sleep or screen saver begins; **Grace period** 0 or minimal; screen saver delay **15 minutes or less** | Same; FileVault enabled |
| **iOS** | **Passcode** profile: **Auto-Lock** **15 minutes or less**; **Require passcode** immediately; **Allow notifications on lock screen** restricted if your risk assessment requires hiding content | Passcode or biometrics to unlock |
| **Android** | **Password** / **Keyguard** policies: **Maximum time to lock** **15 minutes or less**; **Strong authentication** for unlock; disable sensitive lock-screen content if the OS version allows | Work profile or device encryption on |

**Evidence:** MDM profile and compliance report showing the timeout and authentication requirements for all enrolled enclave devices.

## Relationship to cloud sign-in

Workspace and Identity Center sessions are separate from the **device** session lock. Session **length** for web and cloud access is covered by organization policy and the Workspace web session duration test (`ogrl-ac-10` on Google Workspace and AWS). The **screen lock** on the laptop or phone is what satisfies 3.1.10 a to c on endpoints.

Fathom sign-in notice (optional `FATHOM_LOGIN_NOTICE`) is tracked in adversitydotdev/fathom#33 and is not a substitute for endpoint banner or lock.

## POA&M

If MDM is not in place at assessment time, **32 CFR 170.21(a)(2)** allows **3.1.9** (1 point) and **3.1.10** (1 point) on a POA&M until profiles matching this document are deployed and evidenced. The enclave wizard records that choice when you answer that no MDM exists yet.