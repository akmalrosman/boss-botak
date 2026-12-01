# Boss Botak

## Install on a new laptop (Windows)

### 1. Download the project

The repository is private, so ask the owner to add you as a collaborator first.

```powershell
git clone https://github.com/akmalrosman/boss-botak.git
cd boss-botak
flutter pub get
```

### 2. Add the Supabase keys

```powershell
Copy-Item env\env.example.json env\env.json
```

Open `env\env.json` and fill in both values (ask a teammate, or see **Supabase → Project Settings → API Keys**):

- `SUPABASE_URL`: `https://xxxx.supabase.co`, without `/rest/v1/`
- `SUPABASE_PUBLISHABLE_KEY`: starts with `sb_publishable_`

Never use the secret or `service_role` key, and never commit this file.

### 3. Run the app

1. Start an emulator (Android Studio → **Device Manager**) or plug in a phone with USB debugging on.
2. Open the folder in VS Code and run this in its terminal (**Ctrl + `**):

```powershell
flutter run --dart-define-from-file=env/env.json
```

Plain `flutter run` (or **F5**) starts **Demo mode** with sample data on the device.

### Common problems

| Problem | Fix |
|---|---|
| `flutter is not recognized` | Add `C:\flutter\bin` to PATH and open a new terminal |
| `version solving failed` | `flutter upgrade` |
| Cannot find the `--dart-define-from-file` file | Create `env/env.json` (step 2) |
| `Repository not found` | Ask to be added as a collaborator |
| Strange build errors | `flutter clean`, then `flutter pub get` |
