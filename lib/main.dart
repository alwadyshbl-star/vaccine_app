import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart'; // هذا الملف يتم إنشاؤه تلقائياً بواسطة FlutterFire
import 'app.dart'; // استيراد الودجت الرئيسي للتطبيق

void main() async {
  // تأكد من تهيئة Flutter قبل أي عمليات أخرى
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة Firebase لمشروعك
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // on web, IndexedDB corruption can cause an "Internal error opening backing store"
  // which crashes the app.  disabling persistence prevents the SDK from creating
  // or opening the local store.  (developers should still clear storage if they
  // want offline features later.)
  
  // the kIsWeb constant comes from flutter/foundation
  // and allows us to only modify settings on browsers.
  
  // NB: Settings assignment itself won't throw, but enabling persistence does.
  // we simply turn it off entirely here.
  
  // on web, disable persistence to avoid indexedDB errors
  if (kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: false,
    );
  }

  // تشغيل التطبيق
  runApp(const MyApp());
}