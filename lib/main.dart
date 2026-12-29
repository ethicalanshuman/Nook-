
import 'package:flutter/material.dart';

void main() {
  runApp(const NookApp());
}

const Color nookOrange = Color(0xFFF07832);
const Color nookCream = Color(0xFFFFF8EF);
const Color nookDark = Color(0xFF292521);

class NookApp extends StatelessWidget {
  const NookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NOOK',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: nookCream,
        colorScheme: ColorScheme.fromSeed(
          seedColor: nookOrange,
          primary: nookOrange,
          surface: nookCream,
        ),
      ),
      home: const WelcomeScreen(),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 35),

                  Image.asset(
                    'assets/nook_logo.png',
                    height: 95,
                    fit: BoxFit.contain,
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Every space. One place.',
                    style: TextStyle(
                      fontSize: 15,
                      color: nookDark,
                      letterSpacing: 0.5,
                    ),
                  ),

                  const SizedBox(height: 55),

                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Welcome to NOOK',
                      style: TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: nookDark,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Property management, made simple.',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.black54,
                      ),
                    ),
                  ),

                  const SizedBox(height: 35),

                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Continue as',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: nookDark,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  RoleCard(
                    image: 'assets/owner.png',
                    title: 'Owner',
                    subtitle:
                        'Manage properties, tenants and payments',
                    onTap: () {
                      showMessage(context, 'Owner selected');
                    },
                  ),

                  const SizedBox(height: 18),

                  RoleCard(
                    image: 'assets/tenant.png',
                    title: 'Tenant',
                    subtitle:
                        'View bills, payments and maintenance',
                    onTap: () {
                      showMessage(context, 'Tenant selected');
                    },
                  ),

                  const SizedBox(height: 45),

                  const Text(
                    'Simple living. Smarter management.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.black45,
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RoleCard extends StatelessWidget {
  final String image;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const RoleCard({
    super.key,
    required this.image,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: nookOrange.withValues(alpha: 0.18),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              height: 85,
              width: 85,
              child: Image.asset(
                image,
                fit: BoxFit.contain,
              ),
            ),

            const SizedBox(width: 16),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: nookDark,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),

            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 17,
              color: nookOrange,
            ),
          ],
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}
