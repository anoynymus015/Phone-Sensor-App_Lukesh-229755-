# Lab 1: Phone Sensor App & CI/CD Pipeline (`lab1_sensors_cicd`)

A Flutter mobile application that captures live device sensor data, handles runtime hardware permissions gracefully, caches readings locally for offline access, and automatically builds and deploys Android release APKs via GitHub Actions and Firebase App Distribution.

---

## Features

- **Hardware Sensor Integration:**
  - **GPS Location:** Retrieves live latitude and longitude coordinates using `geolocator`.
  - **Motion / Orientation Sensors:** Streams real-time accelerometer/gyroscope telemetry via `sensors_plus`.
  - **Camera Capture:** Captures photos directly on-device using `image_picker` / `camera`.
- **Graceful Runtime Permission Handling:**
  - Requests camera and location permissions safely at runtime and provides clear feedback or recovery prompts if permissions are denied.
- **Offline Local Persistence (`SharedPreferences`):**
  - Caches the latest sensor readings and timestamps locally on the device so data remains accessible even without an internet connection or after restarting the app.
- **Automated CI/CD Pipeline (GitHub Actions + Firebase App Distribution):**
  - Automatically triggers on every push to the `main` branch, builds a signed/release Android APK (`app-release.apk`), and distributes it to the `testers` group in Firebase App Distribution.

---

## Project Structure

```text
lab1_sensors_cicd/
├── .github/
│   └── workflows/
│       └── android-firebase-cd.yml   # GitHub Actions CI/CD workflow
├── android/
│   └── app/
│       └── google-services.json      # Firebase Android config (gitignored locally)
├── lib/
│   └── main.dart                     # App UI, sensor logic, permissions & local caching
├── pubspec.yaml                      # Flutter dependencies
└── README.md                         # Project documentation
```

---

## Local Setup & Running the App

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) installed and added to PATH
- Android Studio / Android SDK with an emulator or physical Android device (USB debugging enabled)
- A Firebase project with an Android app registered

### Installation Steps
1. **Clone the repository:**
   ```bash
   git clone https://github.com/anoynymus015/Phone-Sensor-App_Lukesh-229755-.git
   cd Phone-Sensor-App_Lukesh-229755-
   ```

2. **Add Firebase Configuration Locally:**
   - Download `google-services.json` from **Firebase Console → Project Settings → Your Apps**.
   - Place it at `android/app/google-services.json` *(this file is excluded from Git via `.gitignore`)*.

3. **Install Flutter packages:**
   ```bash
   flutter pub get
   ```

4. **Run the app:**
   ```bash
   flutter run
   ```

---

## CI/CD Deployment (GitHub Actions & Firebase)

Every push to the `main` branch executes `.github/workflows/android-firebase-cd.yml` to build and deploy the Android release APK.

### Required GitHub Repository Secrets
Configure these three secrets under **GitHub Repository → Settings → Secrets and variables → Actions**:

| Secret Name | Description |
| :--- | :--- |
| `FIREBASE_APP_ID` | The Android App ID from Firebase Console (e.g., `1:1234567890:android:abcdef...`) |
| `FIREBASE_SERVICE_CREDENTIALS` | Full JSON content of the Google Cloud Service Account key with the **Firebase App Distribution Admin** role |
| `GOOGLE_SERVICES_JSON` | Full JSON content of `google-services.json` |

### Firebase Tester Group
- Ensure a tester group named **`testers`** exists under **Firebase Console → Release & monitor → App Distribution → Testers & groups**.

---

## Testing & Verification Checklist

- [ ] **Permissions:** Deny location or camera permissions once to verify the app handles denial without crashing and prompts appropriately.
- [ ] **Sensor Telemetry:** Confirm live GPS coordinates, motion sensor updates, and camera capture display properly on-device.
- [ ] **Offline Caching:** Capture/record sensor data, enable Airplane Mode, restart the app, and confirm cached readings load from `SharedPreferences`.
- [ ] **CI/CD Pipeline:** Push a commit to `main`, confirm a green workflow run in the **Actions** tab, and verify the new release appears in **Firebase App Distribution**.
