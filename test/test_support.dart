import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fv/core/clock.dart';
import 'package:fv/data/app_database.dart';

AppDatabase memoryDatabase() {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

// Each test gets an isolated file. Reopening replaces the connection.
class FileDatabase {
  FileDatabase() {
    addTearDown(() async {
      await db.close();
      await _dir.delete(recursive: true);
    });
  }

  final _dir = Directory.systemTemp.createTempSync('fv_test_');
  late AppDatabase db = _open();

  AppDatabase _open() =>
      AppDatabase(NativeDatabase(File('${_dir.path}/fv.sqlite')));

  Future<AppDatabase> reopen() async {
    await db.close();
    return db = _open();
  }
}

class FakeClock {
  FakeClock(this.now);
  DateTime now;
  DateTime call() => now;
  void advance(Duration duration) => now = now.add(duration);
}

RandomSource fixedRandom(double fraction) =>
    () => fraction;
