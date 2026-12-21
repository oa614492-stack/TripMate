import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/place_model.dart';

class FavoritesService {
  CollectionReference<Map<String, dynamic>> _collection(String uid) =>
      FirebaseFirestore.instance.collection('users').doc(uid).collection('favorites');

  Stream<List<PlaceModel>> watchFavorites(String uid) => _collection(uid)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => PlaceModel.fromFirestore(doc.id, doc.data()))
          .toList());

  Future<void> add(String uid, PlaceModel place) =>
      _collection(uid).doc(place.id).set(place.toJson());

  Future<void> remove(String uid, String placeId) =>
      _collection(uid).doc(placeId).delete();

  Future<bool> contains(String uid, String placeId) async =>
      (await _collection(uid).doc(placeId).get()).exists;
}
