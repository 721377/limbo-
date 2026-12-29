# Limbo

Get your projects out of it.

Limbo is a focus app for Windows, for developers who work on several projects at
once. It keeps at most three main tasks for today, times your focus sessions and
asks for the next step when you stop, so that you can pick a project up again
later. It works offline: there are no accounts, no server and no telemetry.

## What works now

- **Today**: up to three main tasks, a Later list, and a review of what is left
  from earlier days.
- **Projects**: create, edit, pause and archive. A project without activity for
  14 days is shown as "In Limbo".
- **Focus timer**: start, pause and stop, with a mini timer that stays on top.
  After a restart it offers to resume or end the session.
- **Where was I?**: a one-line note about the next step when a session ends.
- **Tray panel**: click the Limbo icon next to the clock to see the time spent on
  the current project and today's main tasks, or to switch to another project.

Still to come in version 1: quick capture with a global shortcut, reminders, the
settings page and starting with Windows.

## Run

You need Flutter 3.38 or later, and Visual Studio 2022 with the "Desktop
development with C++" workload and the C++ ATL component.

```
flutter pub get
flutter run -d windows
```

Only one Limbo can run at a time. Starting it again shows the window that is
already open. The close button hides Limbo in the tray; to end it, right-click
the tray icon and choose Quit.

## Test

```
flutter analyze
flutter test
```

## Build

```
flutter build windows --release
```

The app is in `build\windows\x64\runner\Release`. `limbo.exe` needs the other
files in that folder, so copy the whole folder.

### Setup file

After the release build, open `installer\limbo.iss` in Inno Setup 7 and choose
Build > Compile. The setup file is written to `build\installer`. From PowerShell:

```
& "C:\Program Files\Inno Setup 7\ISCC.exe" installer\limbo.iss
```

For a new version, raise `version` in `pubspec.yaml` first. The setup then updates
the installed Limbo. Updating and uninstalling both keep your projects and tasks.

## Keyboard

| Keys | Where | Action |
| --- | --- | --- |
| Ctrl+1, Ctrl+2 | Main window | Open Today or Projects |
| Ctrl+N | Main window | Add a task or project |
| S | Selected task | Start focus |
| Space | Selected task | Mark as done, or open again |
| Enter | Selected task | Edit |
| M | Selected task | Move between main tasks and Later |
| Delete | Selected task | Delete |
| Esc | Next step question | Skip |
| Esc | Tray panel | Close |

## Where the data is

Everything is in one SQLite file:

- Release build: `%LOCALAPPDATA%\limbo\limbo.sqlite`
- Debug and profile builds: `%LOCALAPPDATA%\limbo-dev\limbo.sqlite`

To make a backup, quit Limbo and copy the folder.

## How the code is organised

- `lib/app`: the app itself, its theme, navigation and window modes.
- `lib/core`: the database, dates, shared widgets and the Windows features, which
  are behind interfaces in `lib/core/platform`.
- `lib/features`: one folder for each feature, split into `ui`, `logic` and
  `data`. Widgets never use the database directly.
- `lib/l10n/app_en.arb`: all texts. Add another `app_<language>.arb` to translate
  them.

The display name is set only in `lib/app/app_info.dart`.

## Changing the database

1. Change the tables in `lib/core/database/tables.dart`.
2. Raise `schemaVersion` in `lib/core/database/app_database.dart`, and add an
   `onUpgrade` step to `migration` that changes existing databases.
3. Generate the code again:

   ```
   dart run build_runner build
   ```

4. Export the new schema. Keep the files of older versions, as they are needed to
   test migrations:

   ```
   dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/
   ```
