import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_info.dart';
import 'app_database.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(
    NativeDatabase.createInBackground(_databaseFile()),
  );
  ref.onDispose(database.close);
  return database;
});

File _databaseFile() {
  final localAppData = Platform.environment['LOCALAPPDATA'];
  if (localAppData == null) {
    throw StateError('The LOCALAPPDATA environment variable is not set.');
  }
  return File('$localAppData\\${AppInfo.dataFolder}\\limbo.sqlite');
}
