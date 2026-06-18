import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:territory_hunt/core/app/main_app.dart';
import 'package:territory_hunt/firebase_options.dart';

void main() async {
   // Ensure native bindings are ready
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase using the CLI-generated options
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MainApp());
}

