import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as images;
import 'package:miaged/clothing_photo.dart';
import 'package:miaged/vetement.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'une grande photo détaillée devient un JPEG sous la limite Firestore',
    () async {
      final source = images.Image(width: 1600, height: 1100);
      final random = Random(42);
      for (final pixel in source) {
        pixel.setRgb(
          random.nextInt(256),
          random.nextInt(256),
          random.nextInt(256),
        );
      }
      final png = images.encodePng(source);
      expect(png.length, greaterThan(maxClothingImageBytes));

      final jpeg = await compressClothingPhoto(png);
      final decoded = images.decodeJpg(jpeg)!;
      expect(jpeg.length, lessThanOrEqualTo(maxClothingImageBytes));
      expect(
        max(decoded.width, decoded.height),
        lessThanOrEqualTo(maxClothingPhotoDimension),
      );
      expect(
        decoded.width / decoded.height,
        closeTo(source.width / source.height, .01),
      );
    },
  );

  test('une sélection illisible est rejetée', () async {
    await expectLater(compressClothingPhoto(Uint8List(12)), throwsException);
  });
}
