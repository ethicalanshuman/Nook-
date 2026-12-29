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
          SafeArea(
            child: Column(children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20, compact ? 12 : 22, 20, 0),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: Column(children: [
                        const SizedBox(
                          width: 286,
                          height: 76,
                          child: CustomPaint(painter: NookWordmarkPainter()),
                        ),
                        const SizedBox(height: 2),
                        const Text('Every space. One place.',
                          style: TextStyle(color: ink, fontSize: 18,
                            fontWeight: FontWeight.w600, letterSpacing: -.5)),
                        SizedBox(height: compact ? 30 : 40),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  const Text('Choose Your Role',
                                    style: TextStyle(color: Colors.black,
                                      fontSize: 36, height: 1.12,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.4)),
                                  const SizedBox(width: 7),
                                  Transform.translate(
                                    offset: const Offset(-10, -17),
                                    child: const _AccentLines(),
                                  ),
                                ],
                              ),
                            ),
                          ),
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

class NookWordmarkPainter extends CustomPainter {
  const NookWordmarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Vector outline traced from the approved transparent NOOK wordmark.
    // Even-odd fill preserves the two inner counters of the connected O mark.
    final path = Path()..fillType = PathFillType.evenOdd;
    const contours = <List<Offset>>[
      [Offset(56.75,4.09),Offset(54.72,5.53),Offset(53.82,7.70),Offset(54.05,28.14),Offset(65.53,40.41),Offset(74.99,48.58),Offset(75.67,47.62),Offset(75.44,7.46),Offset(74.09,5.29),Offset(71.39,3.85)],
      [Offset(210.56,5.77),Offset(209.43,8.66),Offset(209.43,66.86),Offset(211.23,70.47),Offset(214.16,71.91),Offset(227.45,71.91),Offset(230.83,69.51),Offset(231.50,67.58),Offset(231.73,43.53),Offset(232.63,43.29),Offset(251.54,65.90),Offset(255.82,69.75),Offset(262.13,71.91),Offset(281.05,71.91),Offset(283.30,70.71),Offset(283.97,69.27),Offset(283.30,66.14),Offset(260.10,41.13),Offset(253.80,38.24),Offset(238.03,38.00),Offset(236.91,36.80),Offset(236.91,35.84),Offset(238.03,34.87),Offset(251.54,34.87),Offset(254.70,34.15),Offset(258.53,31.99),Offset(280.37,8.18),Offset(280.60,5.53),Offset(279.47,4.09),Offset(258.98,3.61),Offset(253.80,5.29),Offset(248.84,9.62),Offset(232.63,30.30),Offset(231.50,29.58),Offset(231.50,7.46),Offset(230.15,4.81),Offset(228.12,3.61),Offset(213.71,3.61)],
      [Offset(4.28,8.66),Offset(2.70,11.54),Offset(1.80,15.87),Offset(1.80,65.90),Offset(2.93,69.27),Offset(4.28,70.71),Offset(7.21,71.91),Offset(19.37,71.91),Offset(21.39,71.19),Offset(23.42,69.03),Offset(24.10,67.10),Offset(24.55,32.95),Offset(27.25,35.35),Offset(49.99,62.77),Offset(56.97,69.27),Offset(61.70,71.43),Offset(68.01,71.91),Offset(71.84,70.47),Offset(74.09,68.06),Offset(75.67,63.25),Offset(75.44,52.91),Offset(68.69,48.10),Offset(57.88,38.48),Offset(31.08,8.42),Offset(27.70,6.01),Offset(19.82,3.13),Offset(13.51,3.13),Offset(8.11,5.05)],
      [Offset(79.27,31.51),Offset(78.59,37.76),Offset(79.27,45.70),Offset(81.30,52.43),Offset(85.80,60.37),Offset(89.40,64.46),Offset(95.26,69.03),Offset(101.34,71.91),Offset(109.22,73.59),Offset(119.13,73.11),Offset(126.34,70.95),Offset(134.44,66.14),Offset(140.75,59.41),Offset(130.61,41.61),Offset(123.18,50.27),Offset(119.80,52.43),Offset(116.20,53.63),Offset(111.47,53.87),Offset(106.97,52.67),Offset(101.34,48.10),Offset(99.54,44.97),Offset(98.19,39.92),Offset(99.09,33.19),Offset(100.89,29.58),Offset(104.27,25.73),Offset(110.12,22.61),Offset(118.00,22.61),Offset(122.28,24.53),Offset(125.21,26.94),Offset(129.94,33.19),Offset(138.95,50.27),Offset(146.60,61.81),Offset(154.71,68.78),Offset(165.07,72.87),Offset(173.40,73.59),Offset(179.93,72.63),Offset(185.56,70.71),Offset(191.87,67.10),Offset(198.40,60.85),Offset(201.55,56.28),Offset(204.03,50.99),Offset(206.28,41.61),Offset(206.28,34.39),Offset(205.15,28.38),Offset(202.00,20.68),Offset(197.95,14.67),Offset(192.77,9.62),Offset(185.79,5.29),Offset(179.71,3.13),Offset(173.63,2.16),Offset(164.84,2.65),Offset(156.74,5.29),Offset(149.98,9.38),Offset(145.25,13.95),Offset(144.80,15.39),Offset(154.94,32.23),Offset(156.06,31.99),Offset(161.47,25.49),Offset(163.94,23.81),Offset(168.22,22.37),Offset(175.20,22.61),Offset(178.58,24.05),Offset(182.41,27.18),Offset(185.11,31.27),Offset(186.24,34.39),Offset(186.01,42.33),Offset(183.99,46.66),Offset(180.83,50.03),Offset(176.10,52.43),Offset(168.00,52.43),Offset(162.14,49.30),Offset(158.54,45.46),Offset(146.60,23.57),Offset(140.75,15.15),Offset(136.69,10.82),Offset(131.06,6.49),Offset(122.28,2.89),Offset(116.43,1.92),Offset(108.09,2.41),Offset(102.01,4.09),Offset(95.48,7.46),Offset(90.53,11.30),Offset(84.67,18.28),Offset(81.30,24.77)]
    ];
    for (final points in contours) {
      path.moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      path.close();
    }
    canvas.save();
    canvas.scale(size.width / 286, size.height / 76);
    canvas.drawPath(path, Paint()..color = orange);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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

class _AccentLines extends StatelessWidget {
  const _AccentLines();
  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 34, height: 36, child: CustomPaint(painter: AccentPainter()));
}

class AccentPainter extends CustomPainter {
  const AccentPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = orange
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    // Small three-ray accent, kept beside the heading without touching letters.
    canvas.drawLine(const Offset(5, 23), const Offset(14, 4), p);
    canvas.drawLine(const Offset(13, 27), const Offset(29, 14), p);
    canvas.drawLine(const Offset(17, 34), const Offset(32, 34), p);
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
