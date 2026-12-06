import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as images;

import 'vetement.dart';

const maxClothingPhotoDimension = 1024;

Future<Uint8List> compressClothingPhoto(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (width, height) {
      if (width >= height && width > maxClothingPhotoDimension) {
        return const ui.TargetImageSize(width: maxClothingPhotoDimension);
      }
      if (height > maxClothingPhotoDimension) {
        return const ui.TargetImageSize(height: maxClothingPhotoDimension);
      }
      return const ui.TargetImageSize();
    },
  );
  final ui.Image photo;
  final ({int width, int height, ByteData data}) pixels;
  try {
    photo = (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }

  try {
    final data = await photo.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    if (data == null) throw const FormatException('Image illisible.');
    pixels = (width: photo.width, height: photo.height, data: data);
  } finally {
    photo.dispose();
  }
  return compute(_encodeJpeg, pixels);
}

Uint8List _encodeJpeg(({int width, int height, ByteData data}) pixels) {
  final rgba = images.Image.fromBytes(
    width: pixels.width,
    height: pixels.height,
    bytes: pixels.data.buffer,
    bytesOffset: pixels.data.offsetInBytes,
    order: images.ChannelOrder.rgba,
  );
  final photo = images.Image(width: rgba.width, height: rgba.height)
    ..clear(images.ColorRgb8(255, 255, 255));
  images.compositeImage(photo, rgba);

  for (final maxDimension in [maxClothingPhotoDimension, 768, 512]) {
    var resized = photo;
    if (photo.width > maxDimension || photo.height > maxDimension) {
      resized = images.copyResize(
        photo,
        width: photo.width >= photo.height ? maxDimension : null,
        height: photo.height > photo.width ? maxDimension : null,
        interpolation: images.Interpolation.average,
      );
    }
    for (final quality in [85, 70, 55]) {
      final jpeg = images.encodeJpg(resized, quality: quality);
      if (jpeg.length <= maxClothingImageBytes) return jpeg;
    }
  }
  throw const FormatException('Image trop volumineuse.');
}
