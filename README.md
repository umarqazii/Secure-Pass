# Secure Pass - Zero-Knowledge Password Manager

Secure Pass is a cross-platform, offline-first password manager built with Flutter and Firebase. It employs a **Zero-Knowledge Architecture**, ensuring that your sensitive data is encrypted locally on your device before it ever touches the cloud.

Even if the cloud database is compromised, attackers (or we) can only see useless gibberish. Your Master Password—and the keys derived from it—**never leave your device**.

---

## 🔒 Security Architecture

The core of Secure Pass is the **Two-Gate security system**.

- **Gate 1 (Identity):** Authenticates your user account using Google Sign-In via `firebase_auth`. This syncs your encrypted vault blob from the cloud but does not decrypt it.
- **Gate 2 (Encryption):** Your vault remains locked behind a local cryptographic key derived from your **Master Password**, which is never stored on the server.

### The Cryptographic Flow

When you enter your Master Password:

1. **Local Derivation:** Your password is combined with a unique, user-specific **Salt** (stored publicly in Firestore) and processed using the **Argon2id** algorithm (memory-hard key derivation).
2. **Key Generation:** This produces a 32-byte **AES-GCM Key** that exists only in your device's RAM for the current session.
3. **Local Decryption:** The encrypted blobs ("gibberish") downloaded from Firestore are decrypted locally using this session key.
4. **Verification:** The key is validated by attempting to decrypt a stored verifier string. If it decrypts to `"VERIFIED"`, the key is correct.

---

## ✨ Features

- **Zero-Knowledge Architecture:** Server stores only encrypted ciphertext.
- **Cross-Platform:** Built with Flutter for Android & iOS.
- **Offline-First:** Works without internet connectivity using Firestore persistence and local secure storage.
- **Dynamic Vault:** Create custom categories (Socials, Work, etc.) and add dynamic fields.
- **Per-Field Encryption:** Toggle encryption individually for each field (e.g., keep username public, encrypt password).
- **Session Security:** Keys are stored in RAM and wiped on logout or app kill.
- **Optimistic UI:** Instant updates and deletions, even offline.
- **Secure Storage:** Uses Android Keystore and iOS Keychain to store non-sensitive metadata (Salt/Verifier) for offline access.

---

## 🛠 Tech Stack

| Layer | Technology |
|-------|------------|
| **Framework** | Flutter & Dart |
| **State Management** | GetX (Reactive State Management) |
| **Backend** | Firebase (Auth, Cloud Firestore) |
| **Cryptography** | `cryptography` (Argon2id KDF, AES-GCM) |
| **Secure Storage** | `flutter_secure_storage` (Android Keystore / iOS Keychain) |

---

## 🚀 Getting Started

Follow these steps to set up the project locally.

### Prerequisites

- Flutter SDK (Latest Stable)
- Dart SDK
- Android Studio / VS Code
- A Firebase Project

### Installation

**1. Clone the Repository:**

```bash
git clone https://github.com/yourusername/secure-pass.git
cd secure-pass
```

**2. Install Dependencies:**

```bash
flutter pub get
```

**3. Firebase Setup:**

- Create a project in the [Firebase Console](https://console.firebase.google.com).
- Enable **Authentication** (Google Sign-In).
- Enable **Cloud Firestore** (Start in Test Mode).
- Add your **SHA-1 Fingerprint** (Debug & Release) to Project Settings.
- Download `google-services.json` and place it in `android/app/`.
- Download `GoogleService-Info.plist` and place it in `ios/Runner/`.

**4. Run the App:**

```bash
flutter run
```

---

## Building for Production (Android)

**1. Generate a keystore** (if you haven't):

```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

**2. Create `android/key.properties`** with your keystore credentials.

**3. Build the Release APK:**

```bash
flutter build apk --release
```

---

## 📂 Folder Structure

```
lib/
├── core/
│   ├── constants/       # App Colors, Strings, Assets
│   └── security/        # CryptoService (Argon2id, AES-GCM logic)
├── data/
│   ├── models/          # User & Vault Models
│   └── services/        # StorageService (Secure Storage)
├── modules/
│   ├── splash/          # Initial Traffic Controller
│   ├── login/           # Google Sign-In Logic
│   ├── create_master_key/  # Setup Master Password Screen
│   └── home/            # Vault UI, Decryption & Add Entry
├── routes/              # App Routes & Pages
├── widgets/             # Reusable UI Components
└── main.dart            # App Entry Point
```

---

## 🤝 Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository.
2. Create a new branch (`git checkout -b feature/AmazingFeature`).
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`).
4. Push to the branch (`git push origin feature/AmazingFeature`).
5. Open a Pull Request.

---

## 📄 License

Distributed under the **MIT License**. See `LICENSE` for more information.

---

**Disclaimer:** This project is for educational purposes. While it uses industry-standard encryption, always audit security code before using it for critical data.
