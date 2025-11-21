import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<String> getOutputFolder() async {
  Directory dir;

  if (Platform.isAndroid) {
    // Visible to user (Downloads/ImageConverter)
    final downloads = Directory(
      '/storage/emulated/0/Download/Image Convert + Resize',
    );

    if (!downloads.existsSync()) {
      downloads.createSync(recursive: true);
    }

    return downloads.path;
  } else {
    // iOS Documents (shows in Files app)
    dir = await getApplicationDocumentsDirectory();
    final output = Directory('${dir.path}/Image Convert + Resize');

    if (!output.existsSync()) {
      output.createSync(recursive: true);
    }

    return output.path;
  }
}