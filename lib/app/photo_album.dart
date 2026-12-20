import 'package:flutter/services.dart';

const _album = MethodChannel('app.stepmath/album');

/// Writes a graded homework photo into the phone's photo album.
Future<void> saveGradedPhoto(Uint8List bytes, {required String name}) {
  return _album.invokeMethod<void>('saveJpeg', {'bytes': bytes, 'name': name});
}
