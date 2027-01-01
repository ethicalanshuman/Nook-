import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'residential_dashboard.dart';

const _orange = Color(0xFFF07832);
const _cream = Color(0xFFFFF8EF);
const _ink = Color(0xFF292521);
const _muted = Color(0xFF706A67);
const _line = Color(0xFFF0DCCB);

class TenantJoinRequest {
  final String name, email, phone, city, buildingCode;
  TenantJoinRequest({required this.name, required this.email, required this.phone,
    required this.city, required this.buildingCode});
  String status = 'Pending approval';
  Map<String, String> tenancy = {};
}

class NookJoinRequests {
  static final List<TenantJoinRequest> requests = [];
  static const _key = 'nook_join_requests_v1';
  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return;
    try {
      final rows = jsonDecode(raw) as List<dynamic>;
      requests
        ..clear()
        ..addAll(rows.map((item) {
          final data = Map<String, dynamic>.from(item as Map);
          final request = TenantJoinRequest(
            name: data['name'] ?? '', email: data['email'] ?? '',
            phone: data['phone'] ?? '', city: data['city'] ?? '',
            buildingCode: data['buildingCode'] ?? '');
          request.status = data['status'] ?? 'Pending approval';
          request.tenancy = Map<String, String>.from(
            (data['tenancy'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? {});
          return request;
        }));
    } catch (_) {
      // Keep the app usable if an older local cache is malformed.
    }
  }
  static Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(requests.map((r) => {
      'name': r.name, 'email': r.email, 'phone': r.phone,
      'city': r.city, 'buildingCode': r.buildingCode,
      'status': r.status, 'tenancy': r.tenancy,
    }).toList()));
  }
  static void add(TenantJoinRequest request) {
    requests.add(request);
    _save();
  }
  static void changed() => _save();
}

class OwnerDashboardScreen extends StatelessWidget {
 const OwnerDashboardScreen({super.key});
 @override Widget build(BuildContext context) => const ResidentialOwnerDashboard();
}

class _JoiningRequestsPage extends StatelessWidget {
  final List<TenantJoinRequest> requests;
  final VoidCallback onChanged;
  const _JoiningRequestsPage({required this.requests, required this.onChanged});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(20), children: [
    const Text('New Joining Requests', style: TextStyle(fontSize: 25,
      fontWeight: FontWeight.w800, color: _ink)),
    const Text('Review tenants who have verified their phone number.',
      style: TextStyle(color: _muted)),
    const SizedBox(height: 16),
    if (requests.isEmpty) const Padding(padding: EdgeInsets.all(24),
      child: Text('No new joining requests yet. Verified tenant requests will appear here.',
        textAlign: TextAlign.center, style: TextStyle(color: _muted))),
    ...requests.map((r) => Card(color: Colors.white, child: Padding(
      padding: const EdgeInsets.all(15), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          Text('${r.email} • ${r.phone}'),
          Text('${r.city} • Code: ${r.buildingCode}'),
          const SizedBox(height: 6),
          Text(r.status, style: const TextStyle(color: _orange, fontWeight: FontWeight.w700)),
          if (r.status == 'Pending approval') Row(children: [
            TextButton(onPressed: () { r.status = 'Rejected'; NookJoinRequests.changed(); onChanged(); },
              child: const Text('Reject', style: TextStyle(color: Colors.red))),
            const Spacer(),
            FilledButton(onPressed: () async {
              final details = await Navigator.push<Map<String,String>>(context,
                MaterialPageRoute(builder: (_) => _TenantApprovalDetails(request: r)));
              if (details != null) { r.tenancy = details; r.status = 'Active tenant'; NookJoinRequests.changed(); onChanged(); }
            }, style: FilledButton.styleFrom(backgroundColor: _orange),
              child: const Text('Confirm & add details')),
          ]),
          if (r.status == 'Active tenant') Text('Room/Flat/Bed: ${r.tenancy['unit']} • Rent: ₹${r.tenancy['rent']} / month'),
        ])))),
  ]);
}

class _TenantApprovalDetails extends StatefulWidget {
  final TenantJoinRequest request;
  const _TenantApprovalDetails({required this.request});
  @override
  State<_TenantApprovalDetails> createState() => _TenantApprovalDetailsState();
}
class _TenantApprovalDetailsState extends State<_TenantApprovalDetails> {
  final _unit = TextEditingController(), _meter = TextEditingController();
  final _rate = TextEditingController(), _rent = TextEditingController();
  String _photo = 'No photo attached (demo)';
  @override
  void dispose() { _unit.dispose(); _meter.dispose(); _rate.dispose(); _rent.dispose(); super.dispose(); }
  Widget _field(TextEditingController c, String label, {bool number = false}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(
      controller: c, keyboardType: number ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label, filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)))));
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Complete tenancy details'), backgroundColor: _cream),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      Text('Tenant: ${widget.request.name}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      _field(_unit, 'Flat / Room / Bed number'),
      _field(_meter, 'Current electricity meter reading', number: true),
      _field(_rent, 'Monthly rent (₹)', number: true),
      _field(_rate, 'Electricity rate per unit (₹)', number: true),
      OutlinedButton.icon(onPressed: () => setState(() => _photo = 'Photo upload will be connected with backend'),
        icon: const Icon(Icons.photo_camera), label: Text(_photo)),
      const SizedBox(height: 12),
      FilledButton(onPressed: () {
        if ([_unit, _meter, _rent, _rate].any((c) => c.text.trim().isEmpty)) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Complete all tenancy details.')));
          return;
        }
        Navigator.pop(context, {'unit': _unit.text.trim(), 'meter': _meter.text.trim(),
          'rent': _rent.text.trim(), 'rate': _rate.text.trim(), 'photo': _photo});
      }, style: FilledButton.styleFrom(backgroundColor: _orange),
        child: const Text('Approve & activate tenant')),
    ]));
}

class AddPropertyScreen extends StatefulWidget {
  const AddPropertyScreen({super.key});
  @override
  State<AddPropertyScreen> createState() => _AddPropertyScreenState();
}
class _AddPropertyScreenState extends State<AddPropertyScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _city = TextEditingController(), _address = TextEditingController(), _rent = TextEditingController();
  String _mode = 'Normal Rental', _kind = 'Flat';
  int _rooms = 1, _beds = 1;
  @override
  void dispose() { _name.dispose(); _city.dispose(); _address.dispose(); _rent.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final hostel = _mode == 'Hostel / PG';
    return Scaffold(backgroundColor: _cream, appBar: AppBar(title: const Text('Add property'), backgroundColor: _cream),
      body: SafeArea(child: Form(key: _form, child: ListView(padding: const EdgeInsets.all(20), children: [
        const Text('List a new property', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 6), const Text('You can add and manage multiple properties.', style: TextStyle(color: _muted)),
        const SizedBox(height: 20), const Text('Property management type', style: TextStyle(fontWeight: FontWeight.w700)),
        _choice(_mode, ['Normal Rental', 'Hostel / PG'], (v) => setState(() { _mode = v; _kind = v == 'Hostel / PG' ? 'Hostel' : 'Flat'; })),
        const SizedBox(height: 16), const Text('Property category', style: TextStyle(fontWeight: FontWeight.w700)),
        _choice(_kind, hostel ? ['Hostel', 'PG', 'Dormitory'] : ['Room', 'Flat', 'House', 'Shop', 'Office'], (v) => setState(() => _kind = v)),
        const SizedBox(height: 16), _input(_name, 'Property name', Icons.home_work, required: true),
        _input(_city, 'City', Icons.location_city, required: true),
        _input(_address, 'Full address', Icons.place, required: true),
        _input(_rent, 'Monthly rent (₹)', Icons.currency_rupee, number: true),
        if (hostel) ...[
          const SizedBox(height: 12), _counter('Number of rooms', _rooms, (v) => setState(() => _rooms = v)),
          _counter('Total beds', _beds, (v) => setState(() => _beds = v)),
          const Text('Hostel / PG mode supports room and bed-level inventory.', style: TextStyle(color: _muted, fontSize: 12)),
        ] else const Padding(padding: EdgeInsets.symmetric(vertical: 12), child: Text('Normal Rental is for independently rented rooms, flats, houses, shops and offices. No bed inventory.', style: TextStyle(color: _muted))),
        const SizedBox(height: 22), SizedBox(height: 54, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: _orange, foregroundColor: Colors.white), onPressed: () {
          if (!_form.currentState!.validate()) return;
          Navigator.pop(context, {'name': _name.text.trim(), 'city': _city.text.trim(), 'address': _address.text.trim(), 'rent': _rent.text.trim(), 'mode': _mode, 'kind': _kind, 'rooms': _rooms, 'beds': hostel ? _beds : 0});
        }, child: const Text('Save property'))),
      ]))));
  }
  Widget _choice(String value, List<String> options, ValueChanged<String> change) => Wrap(spacing: 8, children: options.map((o) => ChoiceChip(label: Text(o), selected: value == o, selectedColor: const Color(0xFFFFE2CC), onSelected: (_) => change(o))).toList());
  Widget _input(TextEditingController c, String hint, IconData icon, {bool required = false, bool number = false}) => Padding(padding: const EdgeInsets.only(top: 12), child: TextFormField(controller: c, keyboardType: number ? TextInputType.number : TextInputType.text, validator: (v) => required && (v == null || v.trim().isEmpty) ? 'Required field' : null, decoration: InputDecoration(prefixIcon: Icon(icon, color: _orange), hintText: hint, filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)))));
  Widget _counter(String label, int value, ValueChanged<int> change) => ListTile(contentPadding: EdgeInsets.zero, title: Text(label), trailing: Row(mainAxisSize: MainAxisSize.min, children: [IconButton(onPressed: value > 1 ? () => change(value - 1) : null, icon: const Icon(Icons.remove_circle_outline)), Text('$value', style: const TextStyle(fontWeight: FontWeight.w800)), IconButton(onPressed: () => change(value + 1), icon: const Icon(Icons.add_circle_outline, color: _orange))]));
}

class TenantDashboardScreen extends StatefulWidget {
  const TenantDashboardScreen({super.key});
  @override
  State<TenantDashboardScreen> createState() => _TenantDashboardScreenState();
}
class _TenantDashboardScreenState extends State<TenantDashboardScreen> {
  int _tab = 0;
  String _query = '';

  void _searchTenantFeatures() {
    showSearch<String?>(
      context: context,
      delegate: _TenantFeatureSearch(),
    ).then((selection) {
      if (!mounted || selection == null) return;
      final normalized = selection.toLowerCase();
      if (normalized.contains('booking')) {
        setState(() => _tab = 1);
      } else if (normalized.contains('payment') || normalized.contains('receipt') || normalized.contains('rent')) {
        setState(() => _tab = 2);
      } else if (normalized.contains('profile') || normalized.contains('account')) {
        setState(() => _tab = 3);
      } else if (normalized.contains('explore') || normalized.contains('room') ||
          normalized.contains('hostel') || normalized.contains('shop') ||
          normalized.contains('office') || normalized.contains('pg')) {
        setState(() {
          _tab = 0;
          _query = normalized.contains('explore') ? '' : selection;
        });
      } else {
        Navigator.push(context, MaterialPageRoute(builder: (_) => _SimpleSection(
          title: selection,
          subtitle: 'This NOOK feature will open here as its workflow is connected.',
          icon: Icons.grid_view_rounded,
        )));
      }
    });
  }
  @override
  Widget build(BuildContext context) {
    final pages = [
      ListView(padding: const EdgeInsets.fromLTRB(18, 14, 18, 28), children: [
        Row(children: [
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('NOOK', style: TextStyle(color: _orange, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            Text('DISCOVER YOUR SPACE', style: TextStyle(color: _muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.7)),
          ])),
          IconButton(onPressed: _searchTenantFeatures, tooltip: 'Search NOOK', icon: const Icon(Icons.search_rounded, color: _ink)),
          IconButton(onPressed: () => setState(() => _tab = 3), tooltip: 'Profile', icon: const CircleAvatar(backgroundColor: _ink, child: Icon(Icons.person_outline, color: _cream))),
        ]),
        const SizedBox(height: 16),
        Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF39332E), Color(0xFF292521)]),
          boxShadow: const [BoxShadow(color: Color(0x29292521), blurRadius: 18, offset: Offset(0, 8))]),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('FIND YOUR NEXT ADDRESS', style: TextStyle(color: Color(0xFFFFB17B), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.7)),
            SizedBox(height: 12),
            Text('A space that\nfeels like yours.', style: TextStyle(color: _cream, fontSize: 28, height: 1.08, fontWeight: FontWeight.w800, letterSpacing: -.6)),
            SizedBox(height: 8),
            Text('Explore places to live, stay and work.', style: TextStyle(color: Color(0xFFD8C7B8), fontSize: 12)),
          ])),
        const SizedBox(height: 18),
        TextField(onChanged: (v) => setState(() => _query = v), decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search, color: _orange), hintText: 'Search city or property',
          filled: true, fillColor: Colors.white, contentPadding: const EdgeInsets.symmetric(vertical: 17),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _orange, width: 1.5)))),
        const SizedBox(height: 24),
        const Row(children: [Expanded(child: Text('Explore categories', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _ink))), Text('DISCOVER', style: TextStyle(color: _muted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.4))]),
        const SizedBox(height: 12),
        if (_query.isEmpty || 'rooms flats independent rental spaces'.contains(_query.toLowerCase()))
          _browseCard('Rooms & Flats', 'Independent rental spaces', Icons.apartment, () => setState(() => _query = 'Rooms & Flats')),
        if (_query.isEmpty || 'hostels pgs hostel choose room bed'.contains(_query.toLowerCase()))
          _browseCard('Hostels & PGs', 'Choose a room or a bed', Icons.bed, () => setState(() => _query = 'Hostels & PGs')),
        if (_query.isEmpty || 'shops offices business spaces'.contains(_query.toLowerCase()))
          _browseCard('Shops & Offices', 'Spaces for your business', Icons.storefront, () => setState(() => _query = 'Shops & Offices')),
        if (_query.isNotEmpty && !'rooms flats independent rental spaces hostels pgs hostel choose room bed shops offices business spaces'.contains(_query.toLowerCase()))
          Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)), child: const Text('No matching category found. Try Rooms, Hostels, PGs, Shops or Offices.', style: TextStyle(color: _muted))),
        const SizedBox(height: 10),
        const Text('Live property listings will appear here when owners publish and verify their properties.', style: TextStyle(color: _muted, fontSize: 12)),
      ]),
      const _SimpleSection(title: 'My bookings', subtitle: 'Your booking requests and stay details will appear here.', icon: Icons.calendar_month),
      const _SimpleSection(title: 'Payments', subtitle: 'View rent dues, payment history and receipts.', icon: Icons.receipt_long),
      const _SimpleSection(title: 'Profile', subtitle: 'Manage your tenant details and preferences.', icon: Icons.person),
    ];
    return Scaffold(backgroundColor: _cream, body: SafeArea(child: pages[_tab]), bottomNavigationBar: NavigationBar(backgroundColor: _ink, indicatorColor: const Color(0xFF5A4031), labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(color: states.contains(WidgetState.selected) ? const Color(0xFFFFB17B) : const Color(0xFFBDB0A4), fontWeight: FontWeight.w700, fontSize: 11)), selectedIndex: _tab, onDestinationSelected: (v) => setState(() => _tab = v), destinations: const [
      NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
      NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Bookings'),
      NavigationDestination(icon: Icon(Icons.payments), label: 'Payments'),
      NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
    ]));
  }
  Widget _browseCard(String title, String sub, IconData icon, VoidCallback onTap) => Material(
    color: Colors.white, borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _line), boxShadow: const [BoxShadow(color: Color(0x0D292521), blurRadius: 12, offset: Offset(0, 4))]),
        child: Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFFFF0E5), borderRadius: BorderRadius.circular(15)), child: Icon(icon, color: _orange, size: 23)),
          const SizedBox(width: 13),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: _ink, fontSize: 14)),
            const SizedBox(height: 3), Text(sub, style: const TextStyle(color: _muted, fontSize: 11)),
          ])),
          const Icon(Icons.arrow_outward_rounded, size: 18, color: _muted),
        ]),
      ),
    ),
  );
}


class _TenantFeatureSearch extends SearchDelegate<String?> {
  final List<String> _features = const [
    'Explore properties', 'Rooms & Flats', 'Hostels & PGs',
    'Shops & Offices', 'My Bookings', 'Booking History',
    'Rent Payments', 'Payment History', 'Digital Receipts',
    'Complaints', 'Maintenance Requests', 'Announcements',
    'NOOK Services', 'Electrician', 'Plumber', 'Cleaning',
    'Rental Agreement', 'Documents', 'Notifications',
    'Profile', 'Account Settings', 'Help & Support',
  ];

  @override
  String get searchFieldLabel => 'Search any feature or action';

  @override
  List<Widget> buildActions(BuildContext context) => [
    if (query.isNotEmpty)
      IconButton(onPressed: () => query = '', icon: const Icon(Icons.clear_rounded)),
  ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
    onPressed: () => close(context, null),
    icon: const Icon(Icons.arrow_back_rounded),
  );

  @override
  Widget buildResults(BuildContext context) => _results();

  @override
  Widget buildSuggestions(BuildContext context) => _results();

  Widget _results() {
    final q = query.trim().toLowerCase();
    final matches = _features.where((feature) =>
      q.isEmpty || feature.toLowerCase().contains(q)).toList();
    if (matches.isEmpty) {
      return const Center(child: Text('No matching feature found.',
        style: TextStyle(color: _muted)));
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 10),
      itemCount: matches.length,
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 58),
      itemBuilder: (context, index) {
        final feature = matches[index];
        return ListTile(
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFFFF0E5),
            child: Icon(Icons.grid_view_rounded, color: _orange, size: 20),
          ),
          title: Text(feature, style: const TextStyle(
            color: _ink, fontWeight: FontWeight.w700)),
          trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15,
            color: _muted),
          onTap: () => close(context, feature),
        );
      },
    );
  }
}

class _SimpleSection extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const _SimpleSection({required this.title, required this.subtitle, required this.icon});
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: _orange, size: 58), const SizedBox(height: 14), Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: _ink)), const SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: _muted)), const SizedBox(height: 18), const Text('This workspace is part of the NOOK UI build. Live account data and payments need backend integration.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 12))])));
}
