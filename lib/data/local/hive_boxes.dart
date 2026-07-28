import 'package:hive_ce_flutter/hive_ce_flutter.dart';

abstract final class HiveBoxes {
  static const songs = 'songs';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<Map>(songs);
  }

  static Box<Map> get songsBox => Hive.box<Map>(songs);
}
