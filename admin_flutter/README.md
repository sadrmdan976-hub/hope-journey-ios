# HOPE JOURNEY — owner admin shell

Internal, owner-only Flutter shell for the existing web console at `/admin/`.
It is **not** part of the public patient release and must not be published on
the website or the public download repository.

- Bundle ID: `com.hopejourney.admin`
- Version: `1.0.0+1` (CI builds `1.0.0+<run number>`)
- Entry: `/admin/enter?token=…` → the normal `/admin/` PIN gate inside a locked
  WebView.
- The server address is baked in but never shown in normal UI. Seven quick taps
  on the logo/title open the owner dialog; the address and admin entry token are
  stored in the iOS Keychain / Android Keystore.
- Navigation is restricted to the configured HTTPS origin.

Build locally:

```sh
flutter pub get
flutter analyze
flutter test
```

The unsigned IPA is produced by `.github/workflows/admin-ios.yml`.
