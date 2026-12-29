import 'package:flutter/material.dart';

void main() => runApp(const NookApp());

const orange = Color(0xFFFF6B00);
const cream = Color(0xFFFFF8F1);
const ink = Color(0xFF171514);
const muted = Color(0xFF5D5960);
const paleOrange = Color(0xFFFFD6B0);
const cardFill = Color(0xFFFFF2E7);
const cardBorder = Color(0xFFF9DDC6);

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

  void _openRole(BuildContext context, String role) {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => RoleEntryScreen(role: role),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(builder: (context, bounds) {
        final compact = bounds.maxHeight < 760;
        return Stack(children: [
          const Positioned.fill(child: ColoredBox(color: cream)),
          const Positioned(left: 0, top: 0, child: _TopLeftShape()),
          SafeArea(
            child: Column(children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20, compact ? 12 : 22, 20, 0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(children: [
                        const Text('NOOK', style: TextStyle(
                          color: orange, fontSize: 76, height: .98,
                          fontWeight: FontWeight.w900, letterSpacing: -5.5)),
                        const SizedBox(height: 2),
                        const Text('Every space. One place.',
                          style: TextStyle(color: ink, fontSize: 18,
                            fontWeight: FontWeight.w600, letterSpacing: -.5)),
                        SizedBox(height: compact ? 30 : 40),
                        SizedBox(
                          width: double.infinity,
                          child: Stack(alignment: Alignment.center, children: [
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 26),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text('Choose Your Role',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.black,
                                    fontSize: 36, height: 1.12,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -1.4)),
                              ),
                            ),
                            const Positioned(right: 2, top: 0,
                              child: _AccentLines()),
                          ]),
                        ),
                        const SizedBox(height: 10),
                        const Text('Continue as:',
                          style: TextStyle(color: muted, fontSize: 22,
                            fontWeight: FontWeight.w600)),
                        SizedBox(height: compact ? 26 : 34),
                        _RoleCard(
                          image: 'assets/owner.png',
                          title: 'Owner',
                          description: 'Manage your property,\nlist hostels, rooms, and\ntrack payments.',
                          onTap: () => _openRole(context, 'Owner'),
                        ),
                        const SizedBox(height: 20),
                        _RoleCard(
                          image: 'assets/tenant.png',
                          title: 'Tenant',
                          description: 'Find rooms, make payments,\nview receipts and raise\ncomplaints.',
                          onTap: () => _openRole(context, 'Tenant'),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: compact ? 126 : 158,
                child: Stack(fit: StackFit.expand, children: [
                  const CustomPaint(painter: CityscapePainter()),
                  Align(
                    alignment: const Alignment(0, -.02),
                    child: TextButton.icon(
                      onPressed: () {
                        if (Navigator.canPop(context)) Navigator.pop(context);
                      },
                      icon: const Icon(Icons.arrow_back, color: ink, size: 31),
                      label: const Text('Back', style: TextStyle(
                        color: ink, fontSize: 25, fontWeight: FontWeight.w600)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
                    ),
                  ),
                  const Positioned(right: -3, bottom: -28,
                    child: _BottomRightShape()),
                ]),
              ),
            ]),
          ),
        ]);
      }),
    );
  }
}

class _StatusBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 7, 24, 0),
    child: SizedBox(height: 22, child: Row(children: [
      const Text('9:41', style: TextStyle(color: ink,
        fontSize: 15, fontWeight: FontWeight.w700)),
      const Spacer(),
      const Icon(Icons.signal_cellular_alt, color: ink, size: 17),
      const SizedBox(width: 5),
      const Icon(Icons.wifi, color: ink, size: 18),
      const SizedBox(width: 5),
      const Icon(Icons.battery_full, color: ink, size: 21),
    ])),
  );
}

class _TopLeftShape extends StatelessWidget {
  const _TopLeftShape();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 132, height: 190,
    child: Stack(children: [
      ClipPath(
        clipper: _TopOrangeClip(),
        child: Container(color: orange),
      ),
      Positioned(top: 108, left: 0,
        child: ClipPath(
          clipper: _LowerPeachClip(),
          child: Container(width: 115, height: 90, color: const Color(0xFFFFE0C5)),
        ),
      ),
    ]),
  );
}

class _TopOrangeClip extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(0, 0)..lineTo(s.width, 0)..cubicTo(60, 0, 65, 24, 0, 105)..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _LowerPeachClip extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(0, 0)..lineTo(s.width, 0)..cubicTo(75, 52, 38, 65, 0, s.height)..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _AccentLines extends StatelessWidget {
  const _AccentLines();
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 48, height: 54, child: CustomPaint(painter: AccentPainter()));
}

class AccentPainter extends CustomPainter {
  const AccentPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = orange..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(8, 28), const Offset(17, 5), p);
    canvas.drawLine(const Offset(22, 37), const Offset(43, 23), p);
    canvas.drawLine(const Offset(25, 48), const Offset(46, 49), p);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RoleCard extends StatelessWidget {
  final String image, title, description;
  final VoidCallback onTap;
  const _RoleCard({required this.image, required this.title,
    required this.description, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: cardFill.withValues(alpha: .82),
    borderRadius: BorderRadius.circular(40),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        height: 150,
        padding: const EdgeInsets.fromLTRB(7, 8, 10, 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(40),
          border: Border.all(color: cardBorder, width: 1.5),
        ),
        child: Row(children: [
          SizedBox(width: 116, height: 132,
            child: Image.asset(image, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.home_work,
                size: 68, color: orange))),
          Container(width: 1.4, height: 112, color: paleOrange),
          const SizedBox(width: 16),
          Expanded(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.black,
                fontSize: 28, fontWeight: FontWeight.w800,
                letterSpacing: -1)),
              const SizedBox(height: 5),
              Text(description, style: const TextStyle(color: muted,
                fontSize: 14, height: 1.28, fontWeight: FontWeight.w500)),
            ],
          )),
          const SizedBox(width: 5),
          Container(width: 48, height: 48,
            decoration: const BoxDecoration(color: paleOrange, shape: BoxShape.circle),
            child: const Icon(Icons.arrow_forward, color: ink, size: 27)),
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
    final window = Paint()..color = const Color(0xFFFFF5EC);
    final ground = Paint()..color = const Color(0xFFFFE9D7);
    final buildings = <Rect>[
      Rect.fromLTWH(0, h*.30, w*.09, h*.43),
      Rect.fromLTWH(w*.08, h*.47, w*.09, h*.30),
      Rect.fromLTWH(w*.22, h*.17, w*.09, h*.60),
      Rect.fromLTWH(w*.33, h*.42, w*.09, h*.35),
      Rect.fromLTWH(w*.45, h*.31, w*.12, h*.46),
      Rect.fromLTWH(w*.59, h*.03, w*.10, h*.74),
      Rect.fromLTWH(w*.72, h*.32, w*.10, h*.45),
      Rect.fromLTWH(w*.85, h*.14, w*.11, h*.63),
    ];
    for (final r in buildings) {
      canvas.drawRect(r, building);
      for (var x = r.left + 5; x < r.right - 3; x += 10) {
        for (var y = r.top + 8; y < r.bottom - 5; y += 12) {
          canvas.drawRRect(RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, 5, 7), const Radius.circular(1)), window);
        }
      }
    }
    canvas.drawOval(Rect.fromLTWH(-w*.08, h*.75, w*1.2, h*.38), ground);
    _tree(canvas, Offset(w*.04, h*.82), h*.15);
    _tree(canvas, Offset(w*.14, h*.88), h*.11);
    _tree(canvas, Offset(w*.34, h*.92), h*.12);
    _tree(canvas, Offset(w*.85, h*.77), h*.28);
  }

  void _tree(Canvas canvas, Offset p, double s) {
    final leaves = Paint()..color = const Color(0xFFFFD2AC);
    final trunk = Paint()..color = const Color(0xFFFFD6B4)..strokeWidth = 4;
    canvas.drawLine(Offset(p.dx, p.dy), Offset(p.dx, p.dy-s*.58), trunk);
    canvas.drawCircle(Offset(p.dx, p.dy-s*.68), s*.28, leaves);
    canvas.drawCircle(Offset(p.dx-s*.18, p.dy-s*.52), s*.22, leaves);
    canvas.drawCircle(Offset(p.dx+s*.18, p.dy-s*.52), s*.22, leaves);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _BottomRightShape extends StatelessWidget {
  const _BottomRightShape();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 145, height: 115,
    child: ClipPath(clipper: _BottomClip(), child: Container(color: orange)),
  );
}

class _BottomClip extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.width, 0)..lineTo(s.width, s.height)..lineTo(0, s.height)
    ..cubicTo(45, 70, 75, 20, s.width, 0)..close();
  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _HomeIndicator extends StatelessWidget {
  const _HomeIndicator();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 3, bottom: 5),
    child: Container(width: 108, height: 5,
      decoration: BoxDecoration(color: Colors.black,
        borderRadius: BorderRadius.circular(8))),
  );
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
