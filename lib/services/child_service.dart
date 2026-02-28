import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/child_model.dart';

class ChildService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const _collection = 'children';

  Future<void> addChild({
    required String parentId,
    required String childName,
    required String birthDate, // ISO string
    required String gender,
  }) async {
    final doc = {
      'parentId': parentId.trim(),
      'childName': childName.trim(),
      'birthDate': birthDate,
      'gender': gender.trim(),
      'approved': false,
      'createdAt': FieldValue.serverTimestamp(),
    };
    await _firestore.collection(_collection).add(doc);
  }

  Stream<List<ChildModel>> childrenForParent(String parentId) {
    final uid = parentId.trim();
    // Stream all documents sorted by createdAt, then filter locally to match
    // any record whose parentId string contains the user's UID. This handles
    // cases where the stored parentId accidentally includes extra text.
    return _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => ChildModel.fromDocument(d))
            .where((c) => c.parentId.contains(uid))
            .toList());
  }

  Future<List<ChildModel>> fetchChildrenForParent(String parentId) async {
    final uid = parentId.trim();
    // try exact match on server side first (fast when values are clean)
    final snap = await _firestore
        .collection(_collection)
        .where('parentId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .get();
    var results = snap.docs.map((d) => ChildModel.fromDocument(d)).toList();
    if (results.isNotEmpty) return results;

    // fallback: scan all children and filter locally
    final all = await _firestore
        .collection(_collection)
        .orderBy('createdAt', descending: true)
        .get();
    return all.docs
        .map((d) => ChildModel.fromDocument(d))
        .where((c) => c.parentId.contains(uid))
        .toList();
  }

  Future<void> setApproved(String childId, bool approved) async {
    await _firestore
        .collection(_collection)
        .doc(childId)
        .update({'approved': approved});
  }

  /// For admin/center usage: returns all children belonging to a specific
  /// user by uid (stored as parentId). This proxies to the parent query.
  Future<List<ChildModel>> fetchChildrenForUser(String userUid) {
    return fetchChildrenForParent(userUid.trim());
  }

  /// stream version for admin UI
  Stream<List<ChildModel>> childrenForUserStream(String userUid) {
    return childrenForParent(userUid.trim());
  }

  /// One-time helper: trims whitespace from stored `parentId` fields across
  /// all documents in the `children` collection. Returns number of updated docs.
  Future<int> trimAllParentIds() async {
    final snap = await _firestore.collection(_collection).get();
    var updated = 0;
    for (final doc in snap.docs) {
      final data = doc.data();
      final raw = data['parentId'];
      if (raw is String) {
        final trimmed = raw.trim();
        if (trimmed != raw) {
          await doc.reference.update({'parentId': trimmed});
          updated++;
        }
      }
    }
    return updated;
  }
}
