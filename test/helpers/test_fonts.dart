import 'dart:io';
import 'package:flutter/services.dart';

/// Real Roboto (`test/fonts`) and Iceland (`assets/fonts`) metrics, since
/// flutter_test's wide placeholder font fakes overflow errors. Read from the
/// repo, not the Flutter SDK cache, which differs between machines and CI.
/// Call inside `tester.runAsync`; paths are relative to the project root.
Future<void> loadTestFonts() async {
  final roboto = FontLoader('Roboto');
  for (final weight in ['regular', 'medium', 'bold']) {
    roboto.addFont(_read('test/fonts/roboto-$weight.ttf'));
  }
  await roboto.load();

  final iceland = FontLoader('Iceland')
    ..addFont(_read('assets/fonts/Iceland-Regular.ttf'));
  await iceland.load();
}

/// Throws when the file is missing, so a font problem fails loudly instead of
/// silently falling back to the placeholder font.
Future<ByteData> _read(String path) async =>
    ByteData.sublistView(Uint8List.fromList(await File(path).readAsBytes()));
