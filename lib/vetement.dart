import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

const maxClothingImageBytes = 250 * 1024;
const maxClothingTitleLength = 100;
const maxClothingSizeLength = 24;
const maxClothingBrandLength = 80;
const maxClothingPrice = 9999999;
const clothingCategories = [
  'Haut',
  'Pull',
  'Pantalon',
  'Short',
  'Jupe',
  'Robe',
  'Veste',
  'Manteau',
  'Autre',
];

class Vetement {
  const Vetement({
    required this.id,
    required this.title,
    required this.category,
    required this.size,
    required this.brand,
    required this.price,
    required this.image,
  });

  factory Vetement.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    return Vetement(
      id: doc.id,
      title: data['title'] as String,
      category: data['category'] as String,
      size: data['size'] as String,
      brand: data['brand'] as String,
      price: data['price'] as int,
      image: (data['image'] as Blob).bytes,
    );
  }

  final String id;
  final String title;
  final String category;
  final String size;
  final String brand;
  final int price;
  final Uint8List image;
}
