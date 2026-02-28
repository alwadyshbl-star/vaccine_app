import 'package:cloud_firestore/cloud_firestore.dart';

class ChildModel {
  final String id;
  final String childName;
  final String birthDate; // stored as ISO string e.g. "2022-06-01"
  final String gender; // "male" or "female"
  final String parentId;
  final bool approved;

  ChildModel({
    required this.id,
    required this.childName,
    required this.birthDate,
    required this.gender,
    required this.parentId,
    required this.approved,
  });

  factory ChildModel.fromDocument(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    // defensively convert and trim strings to avoid mismatches
    String _getString(Map<String, dynamic> m, String key) {
      final v = m[key];
      if (v == null) return '';
      return v.toString().trim();
    }

    return ChildModel(
      id: doc.id,
      childName: _getString(data, 'childName'),
      birthDate: _getString(data, 'birthDate'),
      gender: _getString(data, 'gender'),
      parentId: _getString(data, 'parentId'),
      approved: data['approved'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'childName': childName.trim(),
      'birthDate': birthDate.trim(),
      'gender': gender.trim(),
      'parentId': parentId.trim(),
      'approved': approved,
    };
  }
}
