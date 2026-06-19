import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:territory_hunt/core/app/main_app.dart';
import 'package:territory_hunt/core/config/google_oauth_config.dart';
import 'package:territory_hunt/firebase_options.dart';

void main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await GoogleSignIn.instance.initialize(
    clientId: kIsWeb ? GoogleOAuthConfig.webClientId : null,
    serverClientId: GoogleOAuthConfig.webClientId,
  );

  runApp(const MainApp());
}
