import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'vetement.dart';

class FirestoreStore {
  FirestoreStore(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _cart(String uid) =>
      _user(uid).collection('cart');

  Stream<List<Vetement>> clothes() => _db
      .collection('clothes')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Vetement.fromDocument).toList());

  Future<void> addClothing({
    required String ownerUid,
    required String title,
    required String category,
    required String size,
    required String brand,
    required int price,
    required Uint8List image,
  }) async {
    await _db.collection('clothes').add({
      'ownerUid': ownerUid,
      'title': title,
      'category': category,
      'size': size,
      'brand': brand,
      'price': price,
      'image': Blob(image),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<String>> cartIds(String uid) =>
      _cart(uid)
          .orderBy('addedAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());

  Future<void> addToCart(String uid, String clothingId) =>
      _cart(uid).doc(clothingId).set({'addedAt': FieldValue.serverTimestamp()});

  Future<void> removeFromCart(String uid, String clothingId) =>
      _cart(uid).doc(clothingId).delete();

  Future<Map<String, dynamic>> loadProfile(String uid) async =>
      (await _user(uid).get()).data() ?? {};

  Future<void> saveProfile(
    String uid, {
    required String birthday,
    required String address,
    required String postalCode,
    required String city,
  }) => _user(uid).set({
    'birthday': birthday,
    'address': address,
    'postalCode': postalCode,
    'city': city,
  }, SetOptions(merge: true));
}
