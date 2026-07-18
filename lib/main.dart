import 'package:flutter/material.dart';

const String apiKey = String.fromEnvironment('TMDB_API_KEY');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MovieDiscoveryApp());
}

class MovieDiscoveryApp extends StatelessWidget {
  const MovieDiscoveryApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Movie Discovery',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      ),
      home: const _SplashScreen(),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.movie, size: 84, color: Colors.deepPurple),
              SizedBox(height: 16),
              Text('Movie Discovery', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
              SizedBox(height: 8),
              Text('Loading…', style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      ),
    );
  }
}
