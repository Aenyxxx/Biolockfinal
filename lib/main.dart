import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';

import 'auth/auth_controller.dart';
import 'modules/get_started/get_started.dart';
import 'firebase_options.dart';

late FirebaseDatabase realtimeDB; // 🔹 global reference

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 🔹 Web + Mobile safe way to get database instance
  realtimeDB = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://biolockv2-default-rtdb.firebaseio.com/', // replace with your DB URL
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthController>(
          create: (_) => AuthController(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BIOLOCK',
      theme: ThemeData(
        primaryColor: const Color(0xFF1E63F0),
        fontFamily: 'Montserrat',
      ),
      home: const GetStartedPage(),
    );
  }
}
