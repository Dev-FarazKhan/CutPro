import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RegistrationService {
  static DocumentReference<Map<String, dynamic>> _ref(User user) =>
      FirebaseFirestore.instance.collection('registrations').doc(user.uid);

  static Future<bool> isRegistered(User user) async {
    final doc = await _ref(user).get(const GetOptions(source: Source.server));
    return doc.data()?['registered'] == true;
  }

  static Future<void> register(User user) async {
    final ref = _ref(user);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final doc = await tx.get(ref);
      if (doc.data()?['registered'] == true) return;
      if (doc.exists) throw StateError('Invalid registration record');
      tx.set(ref, {'registered': true, 'createdAt': FieldValue.serverTimestamp()});
    });
  }
}
