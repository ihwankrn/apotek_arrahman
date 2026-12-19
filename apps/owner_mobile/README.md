# Apotek Arrahmanfarma Owner Mobile

Owner Mobile is a read-only monitoring app for OWNER accounts. It uses the
existing NestJS API for login, sales summaries, active products, sales history,
and sale details.

## API address

The Android emulator uses `http://10.0.2.2:3000/api/v1` by default. Override it
when connecting to another backend:

```powershell
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:3000/api/v1
```

For a physical device, use the development computer's LAN address and ensure
the backend is reachable from that device. Android cleartext HTTP is enabled
only for debug builds. Release builds require an HTTPS URL:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com/api/v1
```

The access token and saved OWNER profile are stored with
`flutter_secure_storage`; they are not saved in SharedPreferences. The app
clears the local session on logout or when the API reports an expired token.

## Run and validate

From this directory:

```powershell
flutter pub get
flutter run
flutter test
flutter analyze
```

The MVP includes OWNER login, today's dashboard, low-stock monitoring,
paginated transaction history and details, and date-filtered sales reports.
