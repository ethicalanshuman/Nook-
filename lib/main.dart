import 'package:flutter/material.dart';

void main() => runApp(const NookApp());

const orange = Color(0xFFFF6A00);
const cream = Color(0xFFFFF8F1);
const ink = Color(0xFF171514);
const muted = Color(0xFF5F5A60);
const peach = Color(0xFFFFD7B5);
const line = Color(0xFFF8DCC7);

class NookApp extends StatelessWidget {
  const NookApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'NOOK',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          scaffoldBackgroundColor: cream,
          fontFamily: 'Roboto',
          colorScheme: ColorScheme.fromSeed(seedColor: orange),
        ),
        home: const RoleSelectionScreen(),
      );
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  void _select(BuildContext context, String role) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RoleEntryScreen(role: role),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(builder: (context, constraints) {
        final compact = constraints.maxHeight < 780;
        return Stack(children: [
          const Positioned.fill(child: ColoredBox(color: cream)),
          const Positioned(left: -34, top: -24, child: _TopDecoration()),
          Positioned.fill(
            child: SafeArea(
              child: Column(children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(22, compact ? 22 : 34, 22, 8),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(children: [
                          Image.asset('assets/nook_logo.png',
                              height: compact ? 88 : 105,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Text('NOOK',
                                  style: TextStyle(color: orange, fontSize: 76,
                                      fontWeight: FontWeight.w900, letterSpacing: -5))),
                          const SizedBox(height: 2),
                          const Text('Every space. One place.',
                              style: TextStyle(color: ink, fontSize: 18,
                                  fontWeight: FontWeight.w600, letterSpacing: -.5)),
                          SizedBox(height: compact ? 38 : 50),
                          Stack(alignment: Alignment.topRight, children: [
                            const Padding(
                              padding: EdgeInsets.only(right: 20),
                              child: Text('Choose Your Role',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.black,
                                      fontSize: 36, height: 1.12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.3)),
                            ),
                            const Positioned(top: 0, right: 0,
                                child: _AccentLines()),
                          ]),
                          const SizedBox(height: 12),
                          const Text('Continue as:',
                              style: TextStyle(color: muted, fontSize: 22,
                                  fontWeight: FontWeight.w600)),
                          SizedBox(height: compact ? 28 : 36),
                          _RoleCard(
                            image: 'assets/owner.png',
                            title: 'Owner',
                            description: 'Manage your property,\nlist hostels, rooms, and\ntrack payments.',
                            onTap: () => _select(context, 'Owner'),
                          ),
                          const SizedBox(height: 22),
                          _RoleCard(
                            image: 'assets/tenant.png',
                            title: 'Tenant',
                            description: 'Find rooms, make payments,\nview receipts and raise\ncomplaints.',
                            onTap: () => _select(context, 'Tenant'),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: compact ? 142 : 174,
                  child: Stack(fit: StackFit.expand, children: [
                    const CustomPaint(painter: CityscapePainter()),
                    Positioned(
                      right: -18, bottom: -40,
                      child: Container(
                        width: 190, height: 145,
                        decoration: const BoxDecoration(
                          color: orange,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(130),
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: const Alignment(0, -.05),
                      child: TextButton.icon(
                        onPressed: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          }
                        },
                        icon: const Icon(Icons.arrow_back, color: ink, size: 32),
                        label: const Text('Back', style: TextStyle(
                            color: ink, fontSize: 26, fontWeight: FontWeight.w600)),
                        style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
                      ),
                    ),
                  ]),
                ),
              ]),
            ),
          ),
          const Positioned(right: 0, bottom: 0, child: _BottomOrangeCorner()),
        ]);
      }),
    );
  }
}

class _TopDecoration extends StatelessWidget {
  const _TopDecoration();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 250, height: 280,
    child: Stack(children: [
      Container(
        width: 250, height: 190,
        decoration: const BoxDecoration(
          color: orange,
          borderRadius: BorderRadius.only(bottomRight: Radius.circular(190)),
        ),
      ),
      Positioned(top: 150, left: 0,
        child: Container(width: 180, height: 90,
          decoration: const BoxDecoration(
            color: Color(0xFFFFE1C7),
            borderRadius: BorderRadius.only(bottomRight: Radius.circular(130)),
          ),
        ),
      ),
    ]),
  );
}

class _AccentLines extends StatelessWidget {
  const _AccentLines();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 48, height: 54,
    child: CustomPaint(painter: AccentPainter()),
  );
}

class AccentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = orange..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(8, 28), const Offset(17, 5), p);
    canvas.drawLine(const Offset(22, 37), const Offset(43, 23), p);
    canvas.drawLine(const Offset(25, 48), const Offset(46, 49), p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoleCard extends StatelessWidget {
  final String image;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _RoleCard({required this.image, required this.title,
    required this.description, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFFFFF1E5).withValues(alpha: .72),
    borderRadius: BorderRadius.circular(42),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(42),
      child: Container(
        height: 202,
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(42),
          border: Border.all(color: line, width: 1.7),
        ),
        child: Row(children: [
          SizedBox(
            width: 172, height: 176,
            child: Image.asset(image, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.home_work,
                  size: 82, color: orange)),
          ),
          Container(width: 1.5, height: 154, color: peach),
          const SizedBox(width: 24),
          Expanded(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.black,
                  fontSize: 34, fontWeight: FontWeight.w800,
                  letterSpacing: -1.1)),
              const SizedBox(height: 7),
              Text(description, style: const TextStyle(color: muted,
                  fontSize: 17, height: 1.28, fontWeight: FontWeight.w500)),
            ],
          )),
          const SizedBox(width: 7),
          Container(width: 66, height: 66,
            decoration: const BoxDecoration(color: peach, shape: BoxShape.circle),
            child: const Icon(Icons.arrow_forward, color: ink, size: 34)),
        ]),
      ),
    ),
  );
}

class CityscapePainter extends CustomPainter {
  const CityscapePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final building = Paint()..color = const Color(0xFFFFE5D0);
    final window = Paint()..color = const Color(0xFFFFF2E7);
    final ground = Paint()..color = const Color(0xFFFFE9D7);
    final buildings = <Rect>[
      Rect.fromLTWH(0, h*.39, w*.10, h*.48),
      Rect.fromLTWH(w*.10, h*.57, w*.10, h*.30),
      Rect.fromLTWH(w*.23, h*.25, w*.09, h*.62),
      Rect.fromLTWH(w*.34, h*.49, w*.10, h*.38),
      Rect.fromLTWH(w*.46, h*.35, w*.12, h*.52),
      Rect.fromLTWH(w*.59, h*.10, w*.10, h*.77),
      Rect.fromLTWH(w*.72, h*.38, w*.10, h*.49),
      Rect.fromLTWH(w*.85, h*.17, w*.11, h*.70),
    ];
    for (final r in buildings) {
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), building);
      for (var x = r.left + 8; x < r.right - 5; x += 14) {
        for (var y = r.top + 12; y < r.bottom - 8; y += 17) {
          canvas.drawRect(Rect.fromLTWH(x, y, 6, 8), window);
        }
      }
    }
    canvas.drawOval(Rect.fromLTWH(-w*.08, h*.77, w*1.2, h*.35), ground);
    _tree(canvas, Offset(w*.08, h*.79), h*.15);
    _tree(canvas, Offset(w*.25, h*.86), h*.11);
    _tree(canvas, Offset(w*.83, h*.60), h*.23);
    _tree(canvas, Offset(w*.96, h*.80), h*.12);
  }

  void _tree(Canvas canvas, Offset p, double s) {
    final leaves = Paint()..color = const Color(0xFFFFD4B0);
    final trunk = Paint()..color = const Color(0xFFFFD9BC)..strokeWidth = 5;
    canvas.drawLine(Offset(p.dx, p.dy), Offset(p.dx, p.dy-s*.55), trunk);
    canvas.drawCircle(Offset(p.dx, p.dy-s*.68), s*.30, leaves);
    canvas.drawCircle(Offset(p.dx-s*.20, p.dy-s*.53), s*.22, leaves);
    canvas.drawCircle(Offset(p.dx+s*.20, p.dy-s*.53), s*.22, leaves);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BottomOrangeCorner extends StatelessWidget {
  const _BottomOrangeCorner();
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class RoleEntryScreen extends StatelessWidget {
  final String role;
  const RoleEntryScreen({super.key, required this.role});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    appBar: AppBar(backgroundColor: cream, elevation: 0,
      leading: IconButton(icon: const Icon(Icons.arrow_back, color: ink),
        onPressed: () => Navigator.pop(context))),
    body: Center(child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Continue as $role', style: const TextStyle(fontSize: 28,
          fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 12),
        const Text('Sign-in and phone verification will be added in the next build.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 16, height: 1.5)),
      ]),
    )),
  );
}
