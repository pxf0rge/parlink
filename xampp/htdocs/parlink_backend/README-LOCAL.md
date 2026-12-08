# Local XAMPP Setup — Parlink Backend

## Quick start

1. Start XAMPP (or run setup script):
   ```
   c:\Parlink\xampp\htdocs\parlink_backend\setup_local.bat
   ```

2. API base URL:
   - Browser / PC: `http://127.0.0.1/parlink_backend`
   - Android emulator: `http://10.0.2.2/parlink_backend`
   - Physical phone: `http://YOUR_PC_IP/parlink_backend`

3. Flutter app is configured to use local backend automatically (see `lib/core/config/api_config.dart`).

## Config

Local overrides: `config/config.local.php`

- MySQL: `root` / no password
- Database: `parlink`
- OTP dev code returned in API response (`devOtpCode`)

## Test endpoints

```powershell
# Health
curl -sL http://127.0.0.1/parlink_backend/api/health

# Send OTP
curl -s -X POST http://127.0.0.1/parlink_backend/api/auth/otp/send `
  -H "Content-Type: application/json" `
  -d '{"phoneNumber":"09121234567","purpose":"login"}'

# Cities
curl -sL http://127.0.0.1/parlink_backend/api/cities
```

## Full auth flow

1. POST `/api/auth/otp/send` → get `devOtpCode`
2. POST `/api/auth/otp/verify` with `{phoneNumber, code, purpose:"login"}`
3. If `needsRegistration`: POST `/api/auth/register/complete` with `{registrationToken, firstName, lastName, cityId}`
4. Response includes `accessToken`, `refreshToken`, `user`

## Build APK (local backend)

```powershell
cd c:\Parlink\parlink
flutter build apk --release
```

Use Android emulator for easiest local testing (10.0.2.2 maps to host localhost).
