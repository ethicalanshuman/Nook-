import 'package:flutter/material.dart';

void main() => runApp(const NookApp());

const Color nookOrange = Color(0xFFF07832);
const Color nookCream = Color(0xFFFFF8EF);
const Color nookDark = Color(0xFF292521);
const Color nookMuted = Color(0xFF786F67);

class NookApp extends StatelessWidget {
  const NookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NOOK',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: nookCream,
        colorScheme: ColorScheme.fromSeed(seedColor: nookOrange),
        fontFamily: 'Roboto',
      ),
      home: const WelcomeScreen(),
    );
  }
}

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _chooseRole(BuildContext context, String role) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: nookCream,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD8CFC5),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Continue as $role',
              style: const TextStyle(
                color: nookDark,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your secure sign-in and verification flow will be set up in the next step.',
              style: TextStyle(color: nookMuted, fontSize: 14, height: 1.5),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: nookOrange,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text('Got it', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxHeight < 720;
          return Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: nookCream)),
              const Positioned(
                top: -58,
                left: -58,
                child: _OrangeShape(width: 178, height: 178, radius: 90),
              ),
              const Positioned(
                top: 250,
                right: -72,
                child: _OrangeShape(width: 142, height: 220, radius: 70),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: compact ? 86 : 112,
                child: const IgnorePointer(child: CustomPaint(painter: SkylinePainter())),
              ),
              SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(22, compact ? 8 : 18, 22, compact ? 92 : 118),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Image.asset(
                            'assets/nook_logo.png',
                            height: compact ? 78 : 100,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Text(
                              'NOOK',
                              style: TextStyle(
                                color: nookOrange,
                                fontSize: 48,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 2,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'EVERY SPACE. ONE PLACE.',
                            style: TextStyle(
                              color: nookDark,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.1,
                            ),
                          ),
                          SizedBox(height: compact ? 28 : 42),
                          const Text(
                            'A better way to\nmanage your space.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: nookDark,
                              fontSize: 29,
                              height: 1.13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.7,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Rentals, rooms and people — all in one place.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: nookMuted,
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                          SizedBox(height: compact ? 24 : 32),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'CHOOSE YOUR ROLE',
                              style: TextStyle(
                                color: nookMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 13),
                          _RoleCard(
                            image: 'assets/owner.png',
                            title: 'I am an Owner',
                            subtitle: 'Manage properties, tenants & payments',
                            onTap: () => _chooseRole(context, 'Owner'),
                          ),
                          const SizedBox(height: 14),
                          _RoleCard(
                            image: 'assets/tenant.png',
                            title: 'I am a Tenant',
                            subtitle: 'View bills, payments & requests',
                            onTap: () => _chooseRole(context, 'Tenant'),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.lock_outline_rounded, size: 13, color: nookMuted),
                              SizedBox(width: 6),
                              Text(
                                'Your space. Your details. Securely managed.',
                                style: TextStyle(color: nookMuted, fontSize: 10),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _OrangeShape extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const _OrangeShape({
    required this.width,
    required this.height,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: nookOrange.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String image;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _RoleCard({
    required this.image,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 118,
          padding: const EdgeInsets.fromLTRB(13, 10, 16, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: nookOrange.withValues(alpha: 0.22)),
            boxShadow: [
              BoxShadow(
                color: nookDark.withValues(alpha: 0.045),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF0E3),
                  borderRadius: BorderRadius.circular(17),
                ),
                padding: const EdgeInsets.all(4),
                child: Image.asset(
                  image,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.person_rounded,
                    size: 48,
                    color: nookOrange,
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: nookDark,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: nookMuted,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: nookOrange,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 17),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SkylinePainter extends CustomPainter {
  const SkylinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()..color = const Color(0xFFF4DCCB);
    final detail = Paint()..color = nookOrange.withValues(alpha: 0.28);
    final w = size.width;
    final h = size.height;

    final buildings = <Rect>[
      Rect.fromLTWH(0, h * .48, w * .10, h * .52),
      Rect.fromLTWH(w * .08, h * .30, w * .13, h * .70),
      Rect.fromLTWH(w * .20, h * .55, w * .12, h * .45),
      Rect.fromLTWH(w * .31, h * .20, w * .13, h * .80),
      Rect.fromLTWH(w * .43, h * .43, w * .11, h * .57),
      Rect.fromLTWH(w * .54, h * .32, w * .13, h * .68),
      Rect.fromLTWH(w * .66, h * .52, w * .10, h * .48),
      Rect.fromLTWH(w * .75, h * .25, w * .14, h * .75),
      Rect.fromLTWH(w * .88, h * .45, w * .12, h * .55),
    ];

    for (final rect in buildings) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        base,
      );
      final columns = (rect.width / 13).floor().clamp(1, 4);
      for (var c = 0; c < columns; c++) {
        for (var row = 0; row < 4; row++) {
          final x = rect.left + 5 + c * 12;
          final y = rect.top + 9 + row * 13;
          if (x + 4 < rect.right && y + 6 < rect.bottom) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(x, y, 4, 6),
                const Radius.circular(1),
              ),
              detail,
            );
          }
        }
      }
    }

    final ground = Paint()..color = const Color(0xFFF0D1BB);
    canvas.drawRect(Rect.fromLTWH(0, h - 5, w, 5), ground);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
