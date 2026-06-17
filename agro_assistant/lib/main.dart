import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'services/firebase_options.dart';
import 'screens/shared/landing_screen.dart';
import 'screens/buyer/buyer_dashboard.dart';
import 'screens/seller/seller_dashboard.dart';
import 'screens/delivery/delivery_dashboard.dart';
import 'screens/admin/admin_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase programmatically using our custom options
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
      ],
      child: MaterialApp(
        title: 'AI Agro Assistant',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF16A34A)),
          useMaterial3: true,
        ),
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    // If loading, show splash/spinner
    if (authProvider.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFF16A34A),
          ),
        ),
      );
    }

    // If authenticated, show dashboard
    if (authProvider.isAuthenticated) {
      final role = authProvider.userProfile?['role'] ?? 'buyer';
      if (role == 'buyer') {
        return const BuyerDashboard();
      } else if (role == 'seller') {
        return const SellerDashboard();
      } else if (role == 'delivery') {
        return const DeliveryDashboard();
      } else if (role == 'admin') {
        return const AdminDashboard();
      }
      return const BuyerDashboard(); // fallback
    }

    // Otherwise, show Landing Screen
    return const LandingScreen();
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final profile = authProvider.userProfile;
    final name = profile?['displayName'] ?? 'User';
    final email = authProvider.user?.email ?? '';
    final role = profile?['role'] ?? 'buyer';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              authProvider.logout();
            },
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, size: 64, color: Color(0xFF16A34A)),
              const SizedBox(height: 24),
              Text(
                'Welcome, $name!',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text('Email: $email', style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 8),
              Text('Account Role: $role', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: () {
                  authProvider.logout();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
                child: const Text('Sign Out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
