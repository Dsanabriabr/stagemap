import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:stagemap/app.dart';
import 'package:stagemap/data/local/hive_boxes.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await HiveBoxes.init();
  runApp(const StageMapRoot());
}
