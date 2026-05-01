import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/center_model.dart';

class CenterService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<CenterModel>> streamCenters() {
    return _firestore
        .collection('centers')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(CenterModel.fromDocument).toList());
  }

  Future<CenterModel?> fetchCenterForUser(String userId) async {
    final trimmed = userId.trim();
    final exact = await _firestore
        .collection('centers')
        .where('userId', isEqualTo: trimmed)
        .limit(1)
        .get();
    if (exact.docs.isNotEmpty) {
      return CenterModel.fromDocument(exact.docs.first);
    }

    final all = await _firestore.collection('centers').get();
    for (final doc in all.docs) {
      final model = CenterModel.fromDocument(doc);
      if (model.userId
          .split(',')
          .map((part) => part.trim())
          .contains(trimmed)) {
        return model;
      }
    }
    return null;
  }
}
