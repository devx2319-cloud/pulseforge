# PulseForge — Free Firebase Cloud Sync Setup

PulseForge works **100% offline out-of-the-box** using local storage on your device/browser.
When you're ready to enable **free user accounts & cloud sync** across devices using Firebase's **Spark (free) tier**:

## 1. Create a Free Firebase Project
1. Go to the [Firebase Console](https://console.firebase.google.com/).
2. Click **Add project** and pick a name (e.g. `pulseforge-fitness`). Keep the **Spark (Free)** plan.
3. Under **Build → Authentication → Sign-in method**, enable:
   - **Email/Password**
   - **Anonymous** (optional, for instant guest cloud backups)
4. Under **Build → Firestore Database**, click **Create database** in **Standard** edition and choose a region close to you (e.g. `asia-south1` for Mumbai, India).

## 2. Connect Flutter to Your Project (2 minutes)
Run these commands inside `/pulseforge`:

```bash
# 1. Install FlutterFire CLI (one time)
dart pub global activate flutterfire_cli

# 2. Log in to Firebase and generate lib/firebase_options.dart
npx -y firebase-tools@latest login
flutterfire configure --platforms=android,web
```

## 3. Deploy Security Rules & (Optional) Free Web App Hosting
```bash
npx -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes
# Optional: deploy the web build to free Firebase Hosting
flutter build web --release
npx -y firebase-tools@latest deploy --only hosting
```

## 4. Enable Live Cloud Sync in `lib/firebase_options.dart`
Once `flutterfire configure` generates `lib/firebase_options.dart`, set `FirebaseBootstrap.isConfigured = true` (or uncomment the `DefaultFirebaseOptions.currentPlatform` import in `lib/services/firebase_bootstrap.dart`).

PulseForge will automatically detect Firebase on startup, enable Email/Password sign-up, sign-in, password reset, and sync all workouts, routines, meals, cardio, hydration, sleep, habits, body metrics, and PRs under `/users/{uid}`.
