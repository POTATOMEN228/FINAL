# lab13
for HM

## Narxoz Geotagged Photo Diary (LW13)

Cross-platform Flutter app that captures photos with `image_picker`, tags them with
`geolocator` coordinates, and stores the entries offline with `shared_preferences`.

### Run

```bash
flutter pub get
flutter run            # Android emulator / device
flutter run -d chrome  # laptop/desktop browser
flutter test           # unit + widget tests
```

### Laptop camera on web

`image_picker` only opens a camera on mobile browsers, so **Take Photo** on web opens
an in-app `CameraPreview` backed by `getUserMedia` instead (the `camera` package).
Allow camera access when Chrome asks; if it was blocked, click the camera icon in the
address bar, or use **Choose from Gallery** on the camera screen. Webcam captures are
saved as data URLs so they survive a page reload. Android/iOS still use `image_picker`
with `ImageSource.camera` as required by the lab.

Android emulator tip: set a mock location before fetching GPS:

```bash
adb emu geo fix 76.889709 43.238949
```

### Platform permissions

- `android/app/src/main/AndroidManifest.xml`: `CAMERA`, `ACCESS_FINE_LOCATION`,
  `ACCESS_COARSE_LOCATION`, `READ_MEDIA_IMAGES`.
- `ios/Runner/Info.plist`: `NSCameraUsageDescription`,
  `NSPhotoLibraryUsageDescription`, `NSLocationWhenInUseUsageDescription`.

### In-class defense

**1. Why is `NSCameraUsageDescription` mandatory on iOS?**

Apple treats camera/microphone/photos as protected resources. iOS only grants access
if the app declares a human-readable purpose string in `Info.plist`. Without the key,
the system kills the app the moment it requests the camera (the process terminates
with a privacy violation), so the key is both a store-review requirement and a runtime
safeguard.

**2. What happens when a user selects "Don't ask again" on Android?**

Android records a permanent denial. `Geolocator.requestPermission()` /
`Permission.camera.request()` then return `deniedForever` / `permanentlyDenied`
immediately without showing a system dialog. The app cannot re-prompt; it must explain
the situation and send the user to the system settings page
(`Geolocator.openAppSettings()` / `openAppSettings()`).

**3. How is the GPS flow guarded?**

`Geolocator.isLocationServiceEnabled()` runs first; if device GPS is off, a dialog
offers `Geolocator.openLocationSettings()`. Then `checkPermission()` /
`requestPermission()` handle runtime permission, denials are handled without crashing,
and `getCurrentPosition(accuracy: LocationAccuracy.high)` is wrapped with a timeout and
a last-known-position fallback while a `CircularProgressIndicator` is shown.
