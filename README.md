# Friends Only

An iPhone app that opens Instagram's website with friends' posts, stories and messages, and without Reels, Explore or suggested posts.

It builds, but it hasn't been run on an iPhone yet. The filter has only been tested on a mock-up of Instagram's site.

There are two versions:

| Version | Extra | Needs |
|---|---|---|
| `FriendsOnly` | Works with a Shortcuts automation | Free Apple Account |
| `FriendsOnlyLock` | Locks the official Instagram app with Screen Time | Apple Developer Program, $99 a year |

## Try the free version from Windows

1. Create a public GitHub repository and upload everything in this folder, including the `.github` folder. Builds are free for public repositories.
2. Open the Actions tab. When "Build iPhone app" finishes, download `FriendsOnly` and unzip it to get `FriendsOnly.ipa`.
3. Install Sideloadly on Windows, along with iTunes and iCloud from Apple's website (not the Microsoft Store). Plug in your iPhone, and install the `.ipa` with your Apple Account. A spare account is safer than your main one.
4. On the iPhone, turn on Developer Mode in Settings > Privacy & Security, then trust your account in Settings > General > VPN & Device Management.

Apps installed this way stop opening after 7 days. Install again to renew.

## Before publishing

- Change `BUNDLE_ID` in `project.yml` to something unique to you.
- Ask Apple for Family Controls (Distribution) for the app and for both extensions, `.shieldscreen` and `.shieldbutton`.
- Put a privacy policy online and link it in App Store Connect and in the app.
- Read App Review Guideline 5.2.2. Apple can ask for proof that Instagram allows the app.

## Where things are

- `App/filter.js`: what gets hidden on Instagram's site
- `App/Browser.swift`: shows the site and adds the filter
- `App/SettingsView.swift`: the switches
- `App/AppLock.swift`, `ShieldScreen`, `ShieldButton`: the Screen Time lock
