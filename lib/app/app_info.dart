import 'package:flutter/foundation.dart';

/// Names used across the app.
abstract final class AppInfo {
  /// The display name. Change it here only: windows/CMakeLists.txt reads this
  /// line for the window title and the file details of the executable.
  static const name = 'Limbo';

  /// Folder name of the local data. It is separate from [name] on purpose:
  /// changing it would make the app start with an empty database.
  static const storageId = 'limbo';

  /// Development builds must not touch the real data.
  static const dataFolder = kReleaseMode ? storageId : '$storageId-dev';
}
