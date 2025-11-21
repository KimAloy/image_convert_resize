import 'package:flutter_image_compress/flutter_image_compress.dart';

class SelectedImage {
  final XFile image;
  final int width;
  final int height;

  SelectedImage({required this.image, required this.width, required this.height});

  SelectedImage resizeByPercent(double percent) {
    final newWidth = (width * percent / 100).toInt();
    final newHeight = (height * percent / 100).toInt();
    return SelectedImage(image: image, width: newWidth, height: newHeight);
  }
}