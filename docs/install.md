# Install on the iPhone

Xcode on the Mac installs the app through a USB-C cable. You need an Apple Account (the account that you use for iCloud and the App Store). No paid developer account is needed. The iPhone needs iOS 18 or later, and both devices need an internet connection during the installation. Each step starts with the device on which you do it.

Xcode must be as new as the iPhone. Xcode 26.1 cannot install the app on an iPhone 18 Pro with iOS 27.2: Run stops with "The developer disk image could not be mounted on this device", and the pairing needs the command in Prepare the iPhone. Xcode 27 supports this iPhone and needs macOS Tahoe 26.6 or later.

## Prepare the Mac

Do these steps one time.

1. Mac: open Xcode. In the menu bar, select Xcode > Settings, then the Components tab. If the iOS row shows a Get button, press it and wait until the download ends. The download is several gigabytes.
2. Mac: in the same Settings window, select the Apple Accounts tab. Press the + button at the bottom left, select Apple Account, and sign in. Close the window.
3. Mac: in the menu bar of Xcode, select File > Open, select `MobileLogicPro.xcodeproj` in the project folder, and press Open.
4. Mac: in the left sidebar, press the folder icon at the top, then press the first row, MobileLogicPro, with the blue icon. In the middle of the window, under TARGETS, press MobileLogicPro. Press the Signing & Capabilities tab.
5. Mac: make sure that Automatically manage signing is checked. In the Team menu, select your name followed by (Personal Team). Xcode then shows the warnings "Your team has no devices" and "No profiles were found". They are expected, because Apple makes the signing profile for a specific iPhone. They go away in Install the app, when the iPhone is connected and selected.
6. Mac: if a red error under the Team menu reports that the bundle identifier is not available, change the Bundle Identifier field to a value that nobody else uses, for example `com.yourname.MobileLogicPro`. The error then goes away.

## Prepare the iPhone

Do these steps one time.

1. iPhone: disconnect the interface. The iPhone has one USB-C port, so it connects to the Mac or to the interface, not to both.
2. iPhone and Mac: connect the iPhone to the Mac with a USB-C cable.
3. iPhone: unlock it. When it asks "Trust This Computer?", press Trust and enter the passcode of the iPhone.
4. Mac: if macOS asks to allow the accessory to connect, press Allow.
5. iPhone: open Settings > Privacy & Security and scroll to the bottom. Press Developer Mode and turn it on. Press Restart.
6. iPhone: after the restart, unlock it. When it asks to turn on Developer Mode, press Turn On and enter the passcode.

The Developer Mode row exists only after Xcode used the iPhone. If the row is missing, select the iPhone in Xcode and press Run (steps 1 and 3 of Install the app). Xcode reports that Developer Mode is disabled. Then close the Settings app on the iPhone and open it again.

If Xcode shows "iPhone is not available because pairing is in progress" for more than a minute, unlock the iPhone and run this command in the Terminal app of the Mac, where `iPhone` is the name of the iPhone in `xcrun devicectl list devices`:

```bash
xcrun devicectl manage pair --device iPhone
```

## Install the app

1. Mac: at the top center of the Xcode window, press the device name next to MobileLogicPro and select your iPhone from the list. The first time, Xcode prepares the iPhone for a few minutes. Wait until the message at the top no longer shows progress.
2. iPhone: keep it unlocked.
3. Mac: press the Run button (the triangle at the top left), or press Command-R. The build runs in the Release configuration, which the real-time audio code needs for speed.
4. Mac: if macOS asks for a password so that codesign can use a key, enter the login password of the Mac and press Always Allow.
5. Mac: wait until the top of the window shows "Build Succeeded". The app icon is now on the home screen of the iPhone. The first time, Xcode then reports that it cannot open the app because the developer is not trusted. That is expected. Press OK.
6. iPhone: open Settings > General > VPN & Device Management. Under Developer App, press the row with your Apple Account. Press Trust, then Trust again.
7. Mac: press Run again. The app opens on the iPhone.

## Start the app the first time

1. iPhone: disconnect the cable from the Mac. The app stays on the iPhone.
2. iPhone: connect the interface.
3. iPhone: open MobileLogicPro. When the iPhone asks for Bluetooth access, press Allow. The app uses Bluetooth only for the pedal.
4. iPhone: press the power button of the app. When the iPhone asks for microphone access, press Allow. Without it, the app receives silence. To change the answer later, open Settings > Privacy & Security > Microphone.
5. iPhone: when you stop the first recording, the iPhone asks to add to your Photos. Press Allow.

## Renew the app

With a free Apple Account the app stops opening after 7 days. To renew it, connect the iPhone to the Mac, open the project in Xcode, and press Run. Settings, songs and recordings stay on the iPhone. Renew the app on the day before a gig.

The renewal also works without the cable when the iPhone is unlocked and on the same Wi-Fi network as the Mac. Run these commands in the Terminal app of the Mac, in the project folder, where `iPhone` is the name or identifier of the iPhone in `xcrun devicectl list devices`:

```bash
xcodebuild -project MobileLogicPro.xcodeproj -scheme MobileLogicPro -configuration Release -destination 'generic/platform=iOS' -derivedDataPath build -allowProvisioningUpdates build
xcrun devicectl device install app --device iPhone build/Build/Products/Release-iphoneos/MobileLogicPro.app
```

If the app does not open after the renewal, trust the developer again (step 6 of Install the app).
