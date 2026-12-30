import 'package:flutter/material.dart';

const _orange = Color(0xFFFF6B00);
const _cream = Color(0xFFFFF8F1);
const _ink = Color(0xFF171514);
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
  static void add(TenantJoinRequest request) => requests.add(request);
}

class OwnerDashboardScreen extends StatefulWidget {
  const OwnerDashboardScreen({super.key});
  @override
  State<OwnerDashboardScreen> createState() => _OwnerDashboardScreenState();
}
class _OwnerDashboardScreenState extends State<OwnerDashboardScreen> {
  int _tab = 0;
  final List<Map<String, dynamic>> _properties = [];
  @override
  Widget build(BuildContext context) {
    final pages = [
      _overview(), _propertyList(), const _SimpleSection(title: 'Bookings', subtitle: 'Manage tenant enquiries and booking requests.', icon: Icons.calendar_month_rounded),
      const _SimpleSection(title: 'Payments', subtitle: 'Track rent, due amounts and payment history.', icon: Icons.payments_rounded),
      const _SimpleSection(title: 'Profile', subtitle: 'Your owner account and preferences.', icon: Icons.person_rounded),
    ];
    return Scaffold(backgroundColor: _cream, body: SafeArea(child: pages[_tab]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white, indicatorColor: const Color(0xFFFFE5D2),
        selectedIndex: _tab, onDestinationSelected: (v) => setState(() => _tab = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.apartment_rounded), label: 'Properties'),
          NavigationDestination(icon: Icon(Icons.event_available_rounded), label: 'Bookings'),
          NavigationDestination(icon: Icon(Icons.currency_rupee_rounded), label: 'Payments'),
          NavigationDestination(icon: Icon(Icons.person_outline_rounded), label: 'Profile'),
        ],
      ));
  }
  Widget _header() => Row(children: [
    const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('NOOK', style: TextStyle(color: _orange, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: 1)),
      Text('Owner workspace', style: TextStyle(color: _muted, fontSize: 13)),
    ])),
    IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded, color: _ink)),
    CircleAvatar(backgroundColor: const Color(0xFFFFE5D2), child: const Icon(Icons.person, color: _orange)),
  ]);
  Widget _overview() => ListView(padding: const EdgeInsets.all(20), children: [
    _header(), const SizedBox(height: 24),
    const Text('Good to see you!', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: _ink)),
    const Text('Here is what is happening with your properties.', style: TextStyle(color: _muted)),
    const SizedBox(height: 20),
    Row(children: [
      Expanded(child: _stat('Properties', '${_properties.length}', Icons.apartment_rounded)),
      const SizedBox(width: 10), Expanded(child: _stat('Active listings', '${_properties.length}', Icons.visibility_rounded)),
    ]),
    const SizedBox(height: 10),
    Row(children: [
      Expanded(child: _stat('Bookings', '0', Icons.event_available_rounded)),
      const SizedBox(width: 10), Expanded(child: _stat('Rent collected', '₹0', Icons.currency_rupee_rounded)),
    ]),
    const SizedBox(height: 24),
    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      const Text('Quick actions', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _ink)),
      TextButton(onPressed: () => setState(() => _tab = 1), child: const Text('View all')),
    ]),
    Row(children: [
      Expanded(child: _action('Add property', Icons.add_home_work_rounded, _addProperty)),
      const SizedBox(width: 10),
      Expanded(child: _action('View enquiries', Icons.mark_email_unread_outlined, () => setState(() => _tab = 2))),
    ]),
    const SizedBox(height: 22),
    const Text('Recent properties', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: _ink)),
    const SizedBox(height: 10),
    if (_properties.isEmpty) _empty('No properties added yet', 'Add your first property to start listing on NOOK.'),
    ..._properties.take(3).map(_propertyCard),
  ]);
  Widget _propertyList() => ListView(padding: const EdgeInsets.all(20), children: [
    _header(), const SizedBox(height: 20),
    Row(children: [const Expanded(child: Text('My properties', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: _ink))), IconButton(onPressed: _addProperty, icon: const Icon(Icons.add_circle, color: _orange, size: 32))]),
    if (_properties.isEmpty) _empty('Your property list is empty', 'Add a hostel, PG, flat, house, room, shop or office.'),
    ..._properties.map(_propertyCard),
  ]);
  Widget _stat(String label, String value, IconData icon) => Container(
    padding: const EdgeInsets.all(15), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: _orange), const SizedBox(height: 12),
      Text(value, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: _ink)),
      Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
    ]));
  Widget _action(String label, IconData icon, VoidCallback tap) => InkWell(onTap: tap, borderRadius: BorderRadius.circular(18), child: Container(
    padding: const EdgeInsets.all(17), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _line)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: _orange, size: 28), const SizedBox(height: 12), Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: _ink))])));
  Widget _empty(String title, String subtitle) => Container(
    padding: const EdgeInsets.all(24), margin: const EdgeInsets.symmetric(vertical: 14),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: _line)),
    child: Column(children: [const Icon(Icons.home_work_outlined, size: 48, color: _orange), const SizedBox(height: 10), Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: _ink)), const SizedBox(height: 5), Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: _muted))]));
  Widget _propertyCard(Map<String, dynamic> p) => Container(
    margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _line)),
    child: Row(children: [Container(width: 52, height: 52, decoration: BoxDecoration(color: const Color(0xFFFFEBDD), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.apartment, color: _orange, size: 28)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(p['name'], style: const TextStyle(fontWeight: FontWeight.w800, color: _ink)), Text('${p['mode']} • ${p['kind']}', style: const TextStyle(color: _muted, fontSize: 12)), Text(p['city'], style: const TextStyle(color: _muted, fontSize: 12))])), const Icon(Icons.chevron_right, color: _muted)]));
  Future<void> _addProperty() async {
    final result = await Navigator.push<Map<String, dynamic>>(context, MaterialPageRoute(builder: (_) => const AddPropertyScreen()));
    if (result != null && mounted) setState(() => _properties.add(result));
  }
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
            TextButton(onPressed: () { r.status = 'Rejected'; onChanged(); },
              child: const Text('Reject', style: TextStyle(color: Colors.red))),
            const Spacer(),
            FilledButton(onPressed: () async {
              final details = await Navigator.push<Map<String,String>>(context,
                MaterialPageRoute(builder: (_) => _TenantApprovalDetails(request: r)));
              if (details != null) { r.tenancy = details; r.status = 'Active tenant'; onChanged(); }
            }, style: FilledButton.styleFrom(backgroundColor: _orange),
              child: const Text('Confirm & add details')),
          ]),
          if (r.status == 'Active tenant') Text('Room/Flat/Bed: ${r.tenancy['unit']} • Rent: ₹${r.tenancy['rent']} / month'),
        ]))));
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
  @override
  Widget build(BuildContext context) {
    final pages = [
      ListView(padding: const EdgeInsets.all(20), children: [
        const Text('NOOK', style: TextStyle(color: _orange, fontSize: 25, fontWeight: FontWeight.w900)),
        const Text('Find a place that feels like yours.', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 18),
        TextField(onChanged: (v) => setState(() => _query = v), decoration: InputDecoration(prefixIcon: const Icon(Icons.search, color: _orange), hintText: 'Search by city or property', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)))),
        const SizedBox(height: 20), const Text('Explore stays', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        _browseCard('Rooms & Flats', 'Independent rental spaces', Icons.apartment),
        _browseCard('Hostels & PGs', 'Choose a room or a bed', Icons.bed),
        _browseCard('Shops & Offices', 'Spaces for your business', Icons.storefront),
        const SizedBox(height: 12), const Text('Listings will appear here when owners publish properties.', style: TextStyle(color: _muted)),
      ]),
      const _SimpleSection(title: 'My bookings', subtitle: 'Your booking requests and stay details will appear here.', icon: Icons.calendar_month),
      const _SimpleSection(title: 'Payments', subtitle: 'View rent dues, payment history and receipts.', icon: Icons.receipt_long),
      const _SimpleSection(title: 'Profile', subtitle: 'Manage your tenant details and preferences.', icon: Icons.person),
    ];
    return Scaffold(backgroundColor: _cream, body: SafeArea(child: pages[_tab]), bottomNavigationBar: NavigationBar(backgroundColor: Colors.white, indicatorColor: const Color(0xFFFFE5D2), selectedIndex: _tab, onDestinationSelected: (v) => setState(() => _tab = v), destinations: const [
      NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
      NavigationDestination(icon: Icon(Icons.calendar_month), label: 'Bookings'),
      NavigationDestination(icon: Icon(Icons.payments), label: 'Payments'),
      NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
    ]));
  }
  Widget _browseCard(String title, String sub, IconData icon) => Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(18), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _line)), child: Row(children: [CircleAvatar(backgroundColor: const Color(0xFFFFE5D2), child: Icon(icon, color: _orange)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontWeight: FontWeight.w800, color: _ink)), Text(sub, style: const TextStyle(color: _muted, fontSize: 12))])), const Icon(Icons.arrow_forward_ios, size: 16, color: _muted)]));
}

class _SimpleSection extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  const _SimpleSection({required this.title, required this.subtitle, required this.icon});
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: _orange, size: 58), const SizedBox(height: 14), Text(title, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: _ink)), const SizedBox(height: 8), Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: _muted)), const SizedBox(height: 18), const Text('This workspace is part of the NOOK UI build. Live account data and payments need backend integration.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 12))])));
}
