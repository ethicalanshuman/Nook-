import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'nook_admin_portal.dart';
import 'nook_tenant_portal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'workspace.dart';
import 'hostel_dashboard.dart';
import 'nook_wordmark.dart';
import 'design_system/nook_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://lhnemtrwjdaobtmzbypu.supabase.co',
    publishableKey: 'sb_publishable_NBD4XL9qKHcZ1DaUZJTnow_jiaPN706',
  );
  await NookJoinRequests.load();
  runApp(const NookApp());
}

const orange = Color(0xFFF07832);
const cream = Color(0xFFFFF8EF);
const ink = Color(0xFF292521);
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
    theme: NookTheme.light,
    home: const NookAuthGate(),
  );
}

class NookAuthGate extends StatefulWidget {
  const NookAuthGate({super.key});
  @override
  State<NookAuthGate> createState() => _NookAuthGateState();
}

class _NookAuthGateState extends State<NookAuthGate> {
  Widget? _destination;
  bool _loading = true;

  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _restoreSession();
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      if (!mounted) return;
      if (event.event == AuthChangeEvent.signedOut) {
        setState(() {
          _destination = const RoleSelectionScreen();
          _loading = false;
        });
      } else if (event.event == AuthChangeEvent.signedIn ||
          event.event == AuthChangeEvent.tokenRefreshed ||
          event.event == AuthChangeEvent.userUpdated) {
        setState(() => _loading = true);
        _restoreSession();
      }
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    Widget destination = const RoleSelectionScreen();
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user != null) {
        final roles = await client.from('user_roles')
          .select('role').eq('user_id', user.id);
        final roleSet = (roles as List).map((r) => r['role'].toString()).toSet();
        if (roleSet.contains('owner')) {
          final profile = await client.from('profiles')
            .select('workspace_type').eq('id', user.id).maybeSingle();
          destination = profile?['workspace_type'] == 'hostel'
            ? const HostelOwnerDashboard()
            : const OwnerDashboardScreen();
        } else if (roleSet.contains('tenant')) {
          final prefs = await SharedPreferences.getInstance();
          final pendingKey = 'nook_pending_join_code_' + (user.email ?? '').toLowerCase();
          final pendingCode = prefs.getString(pendingKey);
          if (pendingCode != null && pendingCode.isNotEmpty) {
            try {
              final result = await client.functions.invoke('nook-property-access',
                body: {'action': 'join_property', 'building_code': pendingCode});
              if (result.status >= 200 && result.status < 300) {
                await prefs.remove(pendingKey);
              }
            } catch (_) {
              // Keep the code saved so the tenant can retry after network/auth recovery.
            }
          }
          destination = const NookTenantPortalScreen();
        }
      }
    } catch (_) {
      // A missing or expired session returns to role selection, never to a fake workspace.
      destination = const RoleSelectionScreen();
    }
    if (mounted) setState(() { _destination = destination; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: cream,
        body: Center(child: SizedBox(width: 190, height: 58,
          child: CustomPaint(painter: NookWordmarkPainter()))),
      );
    }
    final destination = _destination ?? const RoleSelectionScreen();
    if (destination is RoleSelectionScreen) {
      return Stack(children: [
        destination,
        Positioned(
          left: 0, right: 0, bottom: 8,
          child: SafeArea(
            top: false,
            child: Center(
              child: TextButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => const NookAdminPortalScreen(),
                )),
                icon: const Icon(Icons.admin_panel_settings_outlined, size: 15),
                label: const Text('Company admin portal'),
                style: TextButton.styleFrom(
                  foregroundColor: muted,
                  textStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ]);
    }
    return destination;
  }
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
      : const TenantPathChoiceScreen();
}

class TenantPathChoiceScreen extends StatelessWidget {
  const TenantPathChoiceScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    appBar: AppBar(backgroundColor: cream, title: const Text('Continue as Tenant')),
    body: ListView(padding: const EdgeInsets.all(22), children: [
      const SizedBox(height: 12),
      const Center(child: SizedBox(width: 190, height: 145,
        child: _TenantPathIllustration())),
      const SizedBox(height: 12),
      const Text('What brings you to NOOK?',
        textAlign: TextAlign.center,
        style: TextStyle(color: ink, fontSize: 27, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const Text('Choose the path that matches your situation.',
        textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 14)),
      const SizedBox(height: 26),
      _TenantPathCard(
        icon: Icons.travel_explore_rounded,
        title: 'Find a place',
        detail: 'Explore rooms, flats, hostels, PGs and business spaces.',
        action: 'Explore NOOK Discover',
        onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => NookDiscoverScreen(
            onAuthRequired: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const TenantLoginScreen())),
          ))),
      ),
      const SizedBox(height: 15),
      _TenantPathCard(
        icon: Icons.key_rounded,
        title: 'I already have a place',
        detail: 'Join your existing property using the code shared by its owner.',
        action: 'Join with building code',
        onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const TenantRegistrationScreen())),
      ),
      const SizedBox(height: 18),
      Center(child: TextButton(
        onPressed: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => const TenantLoginScreen())),
        child: const Text('Already registered? Log in',
          style: TextStyle(color: orange, fontWeight: FontWeight.w800)),
      )),
    ]),
  );
}

class _TenantPathCard extends StatelessWidget {
  final IconData icon;
  final String title, detail, action;
  final VoidCallback onTap;
  const _TenantPathCard({required this.icon, required this.title,
    required this.detail, required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(22),
    child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(19),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: cardBorder, width: 1.3),
        ),
        child: Row(children: [
          Container(width: 54, height: 54,
            decoration: BoxDecoration(color: cardFill,
              borderRadius: BorderRadius.circular(17)),
            child: Icon(icon, color: orange, size: 27)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: ink,
                fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text(detail, style: const TextStyle(color: muted,
                fontSize: 12, height: 1.35)),
              const SizedBox(height: 10),
              Text(action, style: const TextStyle(color: orange,
                fontWeight: FontWeight.w800, fontSize: 12)),
            ])),
          const Icon(Icons.arrow_forward_ios_rounded, color: orange, size: 17),
        ]),
      ),
    ),
  );
}

class _TenantPathIllustration extends StatelessWidget {
  const _TenantPathIllustration();
  @override
  Widget build(BuildContext context) => const Icon(
    Icons.apartment_rounded, size: 112, color: orange);
}

class TenantRegistrationScreen extends StatefulWidget {
  const TenantRegistrationScreen({super.key});
  @override
  State<TenantRegistrationScreen> createState() => _TenantRegistrationScreenState();
}

class _TenantRegistrationScreenState extends State<TenantRegistrationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _accepted = false, _visible = false, _submitting = false;

  @override
  void dispose() {
    _name.dispose(); _email.dispose(); _phone.dispose();
    _password.dispose(); _code.dispose();
    super.dispose();
  }

  InputDecoration _decoration(String label, IconData icon, {Widget? suffix}) =>
    InputDecoration(
      labelText: label, prefixIcon: Icon(icon, color: orange), suffixIcon: suffix,
      filled: true, fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    );

  Widget _input(TextEditingController c, String label, IconData icon,
      {TextInputType type = TextInputType.text,
       String? Function(String?)? validator, Widget? suffix, bool obscure = false}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextFormField(
        controller: c, keyboardType: type, validator: validator, obscureText: obscure,
        decoration: _decoration(label, icon, suffix: suffix),
      ),
    );

  Future<void> _register() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    if (!_accepted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please accept Terms & Conditions and Privacy Policy.')));
      return;
    }
    setState(() => _submitting = true);
    final prefs = await SharedPreferences.getInstance();
    final pendingKey = 'nook_pending_join_code_' + _email.text.trim().toLowerCase();
    await prefs.setString(pendingKey, _code.text.trim().toUpperCase());
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: _email.text.trim(),
        password: _password.text,
        data: {
          'role': 'tenant',
          'display_name': _name.text.trim(),
          'phone': '+91 ' + _phone.text.trim(),
        },
      );
      if (!mounted) return;
      if (response.session != null) {
        await _enterUserWorkspace(context, 'tenant');
      } else {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => TenantEmailConfirmationScreen(email: _email.text.trim()),
        ));
      }
    } on AuthException catch (error) {
      await prefs.remove(pendingKey);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Account creation could not be completed. Check your connection and try again.')));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    appBar: AppBar(backgroundColor: cream, title: const Text('Tenant registration')),
    body: SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 520),
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 30), children: [
        Center(child: SizedBox(
          height: 120, width: 210,
          child: Image.asset('assets/tenant.png', fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(Icons.person_pin, size: 90, color: orange)),
        )),
        const SizedBox(height: 8),
        const Text('Join your building', style: TextStyle(
          fontSize: 27, fontWeight: FontWeight.w900, color: ink)),
        const SizedBox(height: 6),
        const Text('Create your tenant account, then send a joining request using the code shared by your owner.',
          style: TextStyle(color: muted, height: 1.4)),
        const SizedBox(height: 20),
        Form(key: _form, child: Column(children: [
          _input(_name, 'Full name', Icons.person_outline,
            validator: (v) => v == null || v.trim().length < 2 ? 'Enter your full name' : null),
          _input(_email, 'Email address', Icons.email_outlined,
            type: TextInputType.emailAddress,
            validator: (v) => v == null || !v.trim().contains('@') ? 'Enter a valid email address' : null),
          _input(_phone, 'Mobile number', Icons.phone_outlined,
            type: TextInputType.phone,
            validator: (v) => v == null || !RegExp(r'^[0-9]{10}$').hasMatch(v.trim())
              ? 'Enter a 10-digit mobile number' : null),
          _input(_password, 'Create password', Icons.lock_outline,
            obscure: !_visible,
            validator: (v) => v == null || v.length < 8 ||
              !v.contains(RegExp(r'[A-Z]')) || !v.contains(RegExp(r'[a-z]')) ||
              !v.contains(RegExp(r'[0-9]')) || !v.contains(RegExp(r'[^A-Za-z0-9]'))
                ? 'Use 8+ characters with upper, lower, number and symbol' : null,
            suffix: IconButton(
              onPressed: () => setState(() => _visible = !_visible),
              icon: Icon(_visible ? Icons.visibility : Icons.visibility_off)),
          ),
          _input(_code, '10-character building joining code', Icons.key_outlined,
            validator: (v) => v == null || !RegExp(r'^[A-HJ-NP-Z2-9]{10}$')
              .hasMatch(v.trim().toUpperCase()) ? 'Enter the 10-character code from your owner' : null),
        ])),
        CheckboxListTile(
          value: _accepted, onChanged: (v) => setState(() => _accepted = v ?? false),
          contentPadding: EdgeInsets.zero, controlAffinity: ListTileControlAffinity.leading,
          title: const Text('I agree to the Terms & Conditions and Privacy Policy.',
            style: TextStyle(fontSize: 13, color: ink)),
        ),
        const SizedBox(height: 8),
        SizedBox(height: 54, child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: orange, foregroundColor: Colors.white),
          onPressed: _submitting ? null : _register,
          child: Text(_submitting ? 'Creating account…' : 'Create account & request to join'),
        )),
        const SizedBox(height: 14),
        const Text('Phone OTP is postponed. Account verification uses the email confirmation configured for NOOK Auth; the joining code is checked securely on the server.',
          textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 11, height: 1.4)),
        Center(child: TextButton(
          onPressed: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const TenantLoginScreen())),
          child: const Text('Already registered? Log in',
            style: TextStyle(color: orange, fontWeight: FontWeight.w800)),
        )),
      ]),
    ))),
  );
}

class TenantEmailConfirmationScreen extends StatelessWidget {
  final String email;
  const TenantEmailConfirmationScreen({super.key, required this.email});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    appBar: AppBar(backgroundColor: cream),
    body: SafeArea(child: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const SizedBox(width: 210, height: 58,
            child: CustomPaint(painter: NookWordmarkPainter())),
          const SizedBox(height: 28),
          const Icon(Icons.mark_email_read_outlined, color: orange, size: 70),
          const SizedBox(height: 18),
          const Text('Confirm your email', textAlign: TextAlign.center,
            style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Text('Complete the email confirmation sent to $email. Your building code is saved on this device and will be submitted securely after you sign in.',
            textAlign: TextAlign.center, style: const TextStyle(color: muted, height: 1.5)),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, height: 52, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: orange, foregroundColor: Colors.white),
            onPressed: () => Navigator.pushAndRemoveUntil(
              context, MaterialPageRoute(builder: (_) => const TenantLoginScreen()),
              (route) => false,
            ),
            child: const Text('Continue to tenant login'),
          )),
        ]),
      ),
    ))),
  );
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
  bool _submitting = false;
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
                        onPressed: _submitting ? null : () async {
                          final valid = _formKey.currentState?.validate() ?? false;
                          if (!valid) return;
                          if (!_accepted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please accept Terms & Conditions and Privacy Policy.')),
                            );
                            return;
                          }
                          setState(() => _submitting = true);
                          try {
                            final response = await Supabase.instance.client.auth.signUp(
                              email: _email.text.trim(),
                              password: _password.text,
                              data: {
                                'role': 'owner',
                                'display_name': _name.text.trim(),
                                'phone': '+91 ${_phone.text.trim()}',
                                'workspace_type': _ownerType == 'Hostel' ? 'hostel' : 'residential',
                              },
                            );
                            if (!mounted) return;
                            if (response.session != null) {
                              await _enterUserWorkspace(context, 'owner');
                            } else {
                              Navigator.pushReplacement(context, MaterialPageRoute(
                                builder: (_) => OwnerEmailConfirmationScreen(
                                  email: _email.text.trim(),
                                  workspaceType: _ownerType,
                                ),
                              ));
                            }
                          } on AuthException catch (error) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(error.message)),
                              );
                            }
                          } catch (error) {
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Account creation could not be completed. Please try again.')),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _submitting = false);
                          }
                        },
                        child: Text(_submitting ? 'Creating account…' : 'Create Account'),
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


Future<void> _enterUserWorkspace(BuildContext context, String expectedRole) async {
  final client = Supabase.instance.client;
  final user = client.auth.currentUser;
  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please sign in again.')),
    );
    return;
  }
  try {
    final roleRows = await client.from('user_roles')
        .select('role').eq('user_id', user.id);
    final hasRole = (roleRows as List).any(
      (row) => row['role'] == expectedRole,
    );
    if (!hasRole) {
      await client.auth.signOut();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('This account is not registered as a $expectedRole.')),
        );
      }
      return;
    }

    if (expectedRole == 'tenant') {
      final prefs = await SharedPreferences.getInstance();
      final pendingKey = 'nook_pending_join_code_' + (user.email ?? '').toLowerCase();
      final pendingCode = prefs.getString(pendingKey);
      if (pendingCode != null && pendingCode.isNotEmpty) {
        try {
          final result = await client.functions.invoke(
            'nook-property-access',
            body: {'action': 'join_property', 'building_code': pendingCode},
          );
          if (result.status >= 200 && result.status < 300) {
            await prefs.remove(pendingKey);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Joining request sent to the property owner for approval.')));
            }
          } else if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Your account is ready, but the building request could not be submitted.')));
          }
        } on FunctionException catch (error) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Account ready. Join request: ' + error.details.toString())));
          }
        }
      }
    }

    Widget destination;
    if (expectedRole == 'owner') {
      final profile = await client.from('profiles')
          .select('workspace_type').eq('id', user.id).maybeSingle();
      destination = profile?['workspace_type'] == 'hostel'
          ? const HostelOwnerDashboard()
          : const OwnerDashboardScreen();
    } else {
      destination = const NookTenantPortalScreen();
    }
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => destination),
      (route) => false,
    );
  } on PostgrestException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not load your account workspace. Please try again.')),
      );
    }
  }
}

class OwnerEmailConfirmationScreen extends StatelessWidget {
  final String email;
  final String workspaceType;
  const OwnerEmailConfirmationScreen({
    super.key, required this.email, required this.workspaceType,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: cream,
    appBar: AppBar(backgroundColor: cream),
    body: SafeArea(child: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 460),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const SizedBox(width: 210, height: 58,
            child: CustomPaint(painter: NookWordmarkPainter())),
          const SizedBox(height: 32),
          const Icon(Icons.mark_email_read_outlined, color: orange, size: 72),
          const SizedBox(height: 18),
          const Text('Confirm your email',
            textAlign: TextAlign.center,
            style: TextStyle(color: ink, fontSize: 25, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Text('Supabase has started account creation for $email. Complete the email confirmation requested by your account settings, then return here and sign in.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, height: 1.5)),
          const SizedBox(height: 18),
          Container(width: double.infinity, padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFFFFF0E5),
              borderRadius: BorderRadius.circular(15)),
            child: Text('Selected workspace: $workspaceType Owner\nPhone OTP is kept disabled as planned. Your account role and profile are created by the database trigger; no demo OTP is accepted.',
              style: const TextStyle(color: ink, fontSize: 12, height: 1.5))),
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: orange,
                foregroundColor: Colors.white, shape: const StadiumBorder()),
              onPressed: () => Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const OwnerLoginScreen()),
                (route) => false,
              ),
              child: const Text('Continue to owner login'),
            )),
        ]),
      ),
    ))),
  );
}

class TenantLoginScreen extends StatefulWidget {
  const TenantLoginScreen({super.key});
  @override
  State<TenantLoginScreen> createState() => _TenantLoginScreenState();
}
class _TenantLoginScreenState extends State<TenantLoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _visible = false, _submitting = false;
  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }
  Future<void> _login() async {
    if (!_email.text.trim().contains('@') || _password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email address and password.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _email.text.trim(), password: _password.text,
      );
      if (mounted) await _enterUserWorkspace(context, 'tenant');
    } on AuthException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in failed. Please try again.')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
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
          TextField(controller: _email, keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.email_outlined),
              hintText: 'Email Address', filled: true, fillColor: Colors.white,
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
            onPressed: _submitting ? null : _login,
            child: Text(_submitting ? 'Signing in…' : 'Login',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)))),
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
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _visible = false, _submitting = false;
  @override
  void dispose() { _email.dispose(); _password.dispose(); super.dispose(); }
  Future<void> _login() async {
    if (!_email.text.trim().contains('@') || _password.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email address and password.')));
      return;
    }
    setState(() => _submitting = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _email.text.trim(), password: _password.text,
      );
      if (mounted) await _enterUserWorkspace(context, 'owner');
    } on AuthException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in failed. Please try again.')));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
            const Text('Login to your NOOK owner account', textAlign: TextAlign.center,
              style: TextStyle(color: muted, fontSize: 15)),
            const SizedBox(height: 34),
            TextField(controller: _email, keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(prefixIcon: const Icon(Icons.email_outlined),
                hintText: 'Email Address', filled: true, fillColor: Colors.white,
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
              onPressed: _submitting ? null : _login,
              child: Text(_submitting ? 'Signing in…' : 'Login',
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)))),
          ])),
      ))),
    );
  }
}
