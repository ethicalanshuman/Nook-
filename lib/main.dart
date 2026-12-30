import 'package:flutter/material.dart';
import 'workspace.dart';
import 'admin_panel.dart';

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
    routes: {'/admin': (_) => const NookAdminScreen()},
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
              Text(description, maxLines: 3, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted,
                fontSize: 13, height: 1.18, fontWeight: FontWeight.w500)),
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
  Widget build(BuildContext context) => role == 'Owner'
      ? const OwnerRegistrationScreen()
      : const TenantRegistrationScreen();
}

class TenantRegistrationScreen extends StatefulWidget {
  const TenantRegistrationScreen({super.key});
  @override
  State<TenantRegistrationScreen> createState() => _TenantRegistrationScreenState();
}

class _TenantRegistrationScreenState extends State<TenantRegistrationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController();
  final _phone = TextEditingController(), _city = TextEditingController();
  final _code = TextEditingController(), _otp = TextEditingController();
  bool _accepted = false, _otpSent = false, _verified = false;
  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _phone.dispose(); _city.dispose();
    _code.dispose(); _otp.dispose(); super.dispose();
  }
  InputDecoration _field(String label, IconData icon) => InputDecoration(
    labelText: label, prefixIcon: Icon(icon, color: orange), filled: true,
    fillColor: Colors.white, border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16)));
  Widget _input(TextEditingController c, String label, IconData icon,
      {TextInputType type = TextInputType.text}) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: TextFormField(controller: c, keyboardType: type,
      decoration: _field(label, icon),
      validator: (v) => v == null || v.trim().isEmpty ? 'Required field' : null));
  void _sendDemoOtp() {
    if (!_form.currentState!.validate() || !_accepted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Complete all fields and accept Terms & Privacy.')));
      return;
    }
    setState(() => _otpSent = true);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Demo mode: OTP delivery is not connected yet. Enter any 6 digits to preview verification.')));
  }
  void _verifyDemoOtp() {
    if (_otp.text.trim().length != 6 || int.tryParse(_otp.text.trim()) == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Enter a 6-digit demo OTP.')));
      return;
    }
    NookJoinRequests.add(TenantJoinRequest(
      name: _name.text.trim(), email: _email.text.trim(),
      phone: _phone.text.trim(), city: _city.text.trim(),
      buildingCode: _code.text.trim()));
    setState(() => _verified = true);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(backgroundColor: cream, title: const Text('Tenant Registration')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
      Center(child: SizedBox(
        height: 150, width: 230,
        child: Image.asset('assets/tenant.png', fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(Icons.person_pin, size: 110, color: orange)),
      )),
      const SizedBox(height: 10),
      const Text('Join your building', style: TextStyle(fontSize: 27,
        fontWeight: FontWeight.w800, color: ink)),
      const SizedBox(height: 6),
      const Text('Enter your details and the permanent building joining code shared by the owner.',
        style: TextStyle(color: muted)),
      const SizedBox(height: 22),
      if (_verified) ...[
        const Icon(Icons.verified_rounded, color: Colors.green, size: 64),
        const Text('Phone number verified!', textAlign: TextAlign.center,
          style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800, color: ink)),
        const SizedBox(height: 8),
        const Text('Your request is now pending owner approval. The owner will review your details. You do not need to do anything else here.',
          textAlign: TextAlign.center, style: TextStyle(color: muted)),
        const SizedBox(height: 18),
        FilledButton(onPressed: () => Navigator.pop(context),
          style: FilledButton.styleFrom(backgroundColor: orange),
          child: const Text('Done')),
      ] else ...[
        Form(key: _form, child: Column(children: [
          _input(_name, 'Full Name', Icons.person_outline),
          _input(_email, 'Email Address', Icons.email_outlined, type: TextInputType.emailAddress),
          _input(_phone, 'Phone Number', Icons.phone_outlined, type: TextInputType.phone),
          _input(_city, 'City', Icons.location_city),
          _input(_code, 'Building Joining Code', Icons.key_outlined),
        ])),
        CheckboxListTile(value: _accepted,
          onChanged: (v) => setState(() => _accepted = v ?? false),
          contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
          title: const Text('I agree to the Terms & Conditions and Privacy Policy.',
            style: TextStyle(fontSize: 13))),
        if (!_otpSent) SizedBox(height: 52, child: FilledButton(
          onPressed: _sendDemoOtp,
          style: FilledButton.styleFrom(backgroundColor: orange),
          child: const Text('Register Now'))),
        if (_otpSent) ...[
          const Text('Demo OTP verification', style: TextStyle(
            fontSize: 18, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 6),
          const Text('Real SMS OTP will be connected with the backend later.',
            style: TextStyle(color: muted)),
          const SizedBox(height: 12),
          TextField(controller: _otp, keyboardType: TextInputType.number,
            maxLength: 6, decoration: _field('Enter 6-digit OTP', Icons.sms_outlined)),
          SizedBox(height: 52, child: FilledButton(
            onPressed: _verifyDemoOtp,
            style: FilledButton.styleFrom(backgroundColor: orange),
            child: const Text('Verify OTP'))),
        ],
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('Already have an account?',
            style: TextStyle(color: ink, fontSize: 14)),
          TextButton(
            onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const TenantLoginScreen())),
            style: TextButton.styleFrom(foregroundColor: orange,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: const Text('Login', style: TextStyle(
              fontSize: 14, fontWeight: FontWeight.w800)),
          ),
        ]),
      ],
    ])));
}

class OwnerRegistrationScreen extends StatefulWidget {
  const OwnerRegistrationScreen({super.key});
  @override
  State<OwnerRegistrationScreen> createState() => _OwnerRegistrationScreenState();
}

class _OwnerRegistrationScreenState extends State<OwnerRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  String _ownerType = 'Hostel';
  bool _accepted = false;
  bool _showPassword = false;
  bool _showConfirm = false;

  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _phone.dispose();
    _password.dispose(); _confirm.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String hint, IconData icon, {Widget? suffix}) =>
      InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFF89838A), fontSize: 16),
        prefixIcon: Icon(icon, color: const Color(0xFF38363C), size: 22),
        suffixIcon: suffix,
        filled: true,
        fillColor: const Color(0xFFFFFCFA),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Color(0xFFE8DED8), width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: orange, width: 1.7),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(20),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
      );

  Widget _field(TextEditingController controller, String hint, IconData icon,
      {TextInputType keyboard = TextInputType.text, String? Function(String?)? validator,
       Widget? suffix, bool obscure = false}) =>
    TextFormField(controller: controller, keyboardType: keyboard,
      obscureText: obscure, validator: validator, decoration: _decoration(hint, icon, suffix: suffix));

  Widget _ownerChoice(String value, IconData icon, String title, String detail) {
    final selected = _ownerType == value;
    return Expanded(child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => setState(() => _ownerType = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF0E4) : const Color(0xFFFFFCFA),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? orange : const Color(0xFFE8DED8), width: selected ? 1.7 : 1.3),
        ),
        child: Row(children: [
          Icon(icon, color: selected ? orange : ink, size: 25),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ink)),
            const SizedBox(height: 3),
            Text(detail, style: const TextStyle(fontSize: 10, color: muted)),
          ])),
          Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off,
            color: selected ? orange : const Color(0xFFBEB8B5), size: 20),
        ]),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      body: Stack(
        children: [
          const Positioned.fill(child: ColoredBox(color: cream)),
          Positioned(
            top: 0, right: 0,
            child: IgnorePointer(
              child: SizedBox(width: 150, height: 190,
                child: CustomPaint(painter: _RegistrationCornerPainter())),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back, color: ink),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Center(
                      child: SizedBox(
                        width: 230,
                        height: 62,
                        child: CustomPaint(painter: NookWordmarkPainter()),
                      ),
                    ),
                    const Center(
                      child: Text(
                        'Every space. One place.',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: muted),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Center(child: _OwnerHeroIllustration()),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text.rich(
                        TextSpan(children: [
                          TextSpan(text: 'Owner ', style: TextStyle(color: orange)),
                          TextSpan(text: 'Registration', style: TextStyle(color: ink)),
                        ]),
                        style: TextStyle(fontSize: 29, fontWeight: FontWeight.w800, letterSpacing: -1),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Center(
                      child: Text(
                        'List your property and reach more people',
                        style: TextStyle(fontSize: 17, color: muted, fontWeight: FontWeight.w500),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _field(
                      _name, 'Full Name', Icons.person,
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _email, 'Email Address', Icons.email_outlined,
                      keyboard: TextInputType.emailAddress,
                      validator: (v) => (v == null || !v.trim().contains('@') || !v.trim().split('@').last.contains('.')) ? 'Enter a valid email address' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFCFA),
                            border: Border.all(color: const Color(0xFFE8DED8), width: 1.4),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('+91  ▾', style: TextStyle(fontWeight: FontWeight.w700, color: ink)),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: _field(
                            _phone, 'Mobile Number', Icons.phone,
                            keyboard: TextInputType.phone,
                            validator: (v) => (v == null || v.trim().length != 10 || int.tryParse(v.trim()) == null) ? 'Enter 10-digit mobile number' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 17),
                    const Text('I am registering as:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ink)),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        _ownerChoice('Hostel', Icons.apartment, 'Hostel Owner', 'Hostel / PG / Dormitory'),
                        const SizedBox(width: 10),
                        _ownerChoice('Residential', Icons.home, 'Residential Owner', 'Apartment / Building / Rooms'),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _field(
                      _password, 'Create Password', Icons.lock,
                      obscure: !_showPassword,
                      suffix: IconButton(
                        icon: Icon(_showPassword ? Icons.visibility : Icons.visibility_off, color: muted),
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                      ),
                      validator: (v) => (v == null || v.length < 8 || !v.contains(RegExp(r'[A-Z]')) || !v.contains(RegExp(r'[a-z]')) || !v.contains(RegExp(r'[0-9]')) || !v.contains(RegExp(r'[^A-Za-z0-9]'))) ? 'Use 8+ chars with upper, lower, number & symbol' : null,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _confirm, 'Re-enter Create Password', Icons.lock,
                      obscure: !_showConfirm,
                      suffix: IconButton(
                        icon: Icon(_showConfirm ? Icons.visibility : Icons.visibility_off, color: muted),
                        onPressed: () => setState(() => _showConfirm = !_showConfirm),
                      ),
                      validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFFFF1E7), borderRadius: BorderRadius.circular(16)),
                      child: const Text(
                        'Strong password: 8+ characters, uppercase and lowercase letters, a number and a special character.',
                        style: TextStyle(color: muted, fontSize: 12, height: 1.4),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _accepted,
                          activeColor: orange,
                          onChanged: (v) => setState(() => _accepted = v ?? false),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 11),
                            child: Text.rich(
                              TextSpan(children: [
                                const TextSpan(text: 'I agree to the '),
                                TextSpan(text: 'Terms & Conditions', style: const TextStyle(color: orange, fontWeight: FontWeight.w700)),
                                const TextSpan(text: ' and '),
                                TextSpan(text: 'Privacy Policy', style: const TextStyle(color: orange, fontWeight: FontWeight.w700)),
                              ]),
                              style: const TextStyle(color: ink, fontSize: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 58,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: orange,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                          elevation: 0,
                          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        onPressed: () {
                          final valid = _formKey.currentState?.validate() ?? false;
                          if (!valid) return;
                          if (!_accepted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please accept Terms & Conditions and Privacy Policy.')),
                            );
                            return;
                          }
                          Navigator.push(context, MaterialPageRoute(builder: (_) => OtpVerificationScreen(phone: '+91 ' + _phone.text.trim())));
                        },
                        child: const Text('Register Now'),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Already have an account?',
                          style: TextStyle(color: ink, fontSize: 14)),
                        TextButton(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const OwnerLoginScreen()),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: orange,
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Login',
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const _OrangeWaveFooter(),
                  ],
                ),
              ),
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }
}

class _RegistrationCornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(size.width * .38, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * .78)
      ..cubicTo(size.width * .78, size.height * .62,
          size.width * .65, size.height * .28, size.width * .38, 0)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFFFFE2CC));
    final q = Path()
      ..moveTo(size.width * .67, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * .43)
      ..cubicTo(size.width * .84, size.height * .34,
          size.width * .76, size.height * .15, size.width * .67, 0)
      ..close();
    canvas.drawPath(q, Paint()..color = const Color(0xFFFF8A3D));
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _OwnerHeroIllustration extends StatelessWidget {
  const _OwnerHeroIllustration();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 190,
    child: Image.asset(
      'assets/building.jpg',
      fit: BoxFit.contain,
      alignment: Alignment.center,
      errorBuilder: (_, __, ___) => const Center(
        child: Icon(Icons.apartment_rounded, color: orange, size: 112),
      ),
    ),
  );
}

class _OrangeWaveFooter extends StatelessWidget {
  const _OrangeWaveFooter();
  @override
  Widget build(BuildContext context) => SizedBox(height: 34,
    child: CustomPaint(painter: _OrangeWavePainter()));
}
class _OrangeWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Path()..moveTo(0,s.height*.5)..quadraticBezierTo(s.width*.25,s.height*1.25,s.width*.52,s.height*.72)..quadraticBezierTo(s.width*.78,s.height*.18,s.width,s.height*.62)..lineTo(s.width,s.height)..lineTo(0,s.height)..close();
    canvas.drawPath(p,Paint()..color=orange);
    final q = Path()..moveTo(0,s.height*.25)..quadraticBezierTo(s.width*.28,s.height*.95,s.width*.55,s.height*.48)..quadraticBezierTo(s.width*.82,s.height*.05,s.width,s.height*.36);
    canvas.drawPath(q,Paint()..color=const Color(0xFFFFC27D)..style=PaintingStyle.stroke..strokeWidth=5);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


class OtpVerificationScreen extends StatefulWidget {
  final String phone;
  const OtpVerificationScreen({super.key, required this.phone});
  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final List<TextEditingController> _codes = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focus = List.generate(6, (_) => FocusNode());
  @override
  void dispose() {
    for (final c in _codes) { c.dispose(); }
    for (final f in _focus) { f.dispose(); }
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(backgroundColor: cream, elevation: 0,
        leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: ink))),
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 25),
            const SizedBox(height: 62, child: CustomPaint(painter: NookWordmarkPainter())),
            const Center(child: Text('Every space. One place.', style: TextStyle(color: muted))),
            const SizedBox(height: 45),
            const Icon(Icons.verified_user_outlined, color: orange, size: 82),
            const SizedBox(height: 22),
            const Text('Verify Your Mobile Number', textAlign: TextAlign.center,
              style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            const Text("We've sent a 6-digit OTP to", textAlign: TextAlign.center, style: TextStyle(color: muted)),
            const SizedBox(height: 8),
            Text(widget.phone, textAlign: TextAlign.center,
              style: const TextStyle(color: ink, fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 30),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: List.generate(6, (i) =>
              SizedBox(width: 46, child: TextField(
                controller: _codes[i], focusNode: _focus[i], textAlign: TextAlign.center,
                keyboardType: TextInputType.number, maxLength: 1,
                decoration: InputDecoration(counterText: '', filled: true, fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(13),
                    borderSide: const BorderSide(color: orange, width: 2))),
                onChanged: (v) { if (v.isNotEmpty && i < 5) FocusScope.of(context).requestFocus(_focus[i + 1]); },
              )))),
            const SizedBox(height: 28),
            SizedBox(height: 54, child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: orange, foregroundColor: Colors.white,
                shape: const StadiumBorder()),
              onPressed: () {
                final otp = _codes.map((c) => c.text).join();
                if (otp.length != 6) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter all 6 OTP digits.')));
                  return;
                }
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const OwnerDashboardScreen()));
              },
              child: const Text('Verify OTP', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)))),
            const SizedBox(height: 24),
            const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.shield_outlined, color: orange, size: 18), SizedBox(width: 8),
              Text('Your information is secure with NOOK', style: TextStyle(color: muted, fontSize: 12)),
            ]),
          ])),
      ))),
    );
  }
}

class TenantLoginScreen extends StatefulWidget {
  const TenantLoginScreen({super.key});
  @override
  State<TenantLoginScreen> createState() => _TenantLoginScreenState();
}
class _TenantLoginScreenState extends State<TenantLoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _visible = false;
  @override
  void dispose() { _phone.dispose(); _password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    appBar: AppBar(backgroundColor: cream, elevation: 0,
      leading: IconButton(onPressed: () => Navigator.pop(context),
        icon: const Icon(Icons.arrow_back, color: ink))),
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 28),
          const SizedBox(height: 62, child: CustomPaint(painter: NookWordmarkPainter())),
          const Center(child: Text('Every space. One place.', style: TextStyle(color: muted))),
          const SizedBox(height: 52),
          const Text('Welcome Back', textAlign: TextAlign.center,
            style: TextStyle(fontSize: 30, color: ink, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Login to your NOOK tenant account', textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 15)),
          const SizedBox(height: 34),
          TextField(controller: _phone, keyboardType: TextInputType.phone,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.phone),
              hintText: 'Mobile Number (+91)', filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)))),
          const SizedBox(height: 14),
          TextField(controller: _password, obscureText: !_visible,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.lock),
              hintText: 'Password', filled: true, fillColor: Colors.white,
              suffixIcon: IconButton(icon: Icon(_visible ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _visible = !_visible)),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)))),
          const SizedBox(height: 24),
          SizedBox(height: 54, child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: orange,
              foregroundColor: Colors.white, shape: const StadiumBorder()),
            onPressed: () {
              if (_phone.text.trim().length != 10 || _password.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Enter your 10-digit mobile number and password.')));
                return;
              }
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Tenant login UI is ready. Authentication backend is not connected yet.')));
            },
            child: const Text('Login', style: TextStyle(fontSize: 17,
              fontWeight: FontWeight.w700)))),
        ]),
      ),
    ))),
  );
}

class OwnerLoginScreen extends StatefulWidget {
  const OwnerLoginScreen({super.key});
  @override
  State<OwnerLoginScreen> createState() => _OwnerLoginScreenState();
}
class _OwnerLoginScreenState extends State<OwnerLoginScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _visible = false;
  @override
  void dispose() { _phone.dispose(); _password.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(backgroundColor: cream, elevation: 0,
        leading: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: ink))),
      body: SafeArea(child: Center(child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SizedBox(height: 28),
            const SizedBox(height: 62, child: CustomPaint(painter: NookWordmarkPainter())),
            const Center(child: Text('Every space. One place.', style: TextStyle(color: muted))),
            const SizedBox(height: 52),
            const Text('Welcome Back', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 30, color: ink, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Login to your NOOK owner account', textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 15)),
            const SizedBox(height: 34),
            TextField(controller: _phone, keyboardType: TextInputType.phone,
              decoration: InputDecoration(prefixIcon: const Icon(Icons.phone), hintText: 'Mobile Number (+91)',
                filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)))),
            const SizedBox(height: 14),
            TextField(controller: _password, obscureText: !_visible,
              decoration: InputDecoration(prefixIcon: const Icon(Icons.lock), hintText: 'Password',
                filled: true, fillColor: Colors.white,
                suffixIcon: IconButton(icon: Icon(_visible ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _visible = !_visible)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)))),
            const SizedBox(height: 24),
            SizedBox(height: 54, child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: orange, foregroundColor: Colors.white, shape: const StadiumBorder()),
              onPressed: () {
                if (_phone.text.trim().length != 10 || _password.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Enter your 10-digit mobile number and password.')));
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('Login screen is ready. Connect authentication backend to sign in.')));
              },
              child: const Text('Login', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)))),
          ])),
      ))),
    );
  }
}
