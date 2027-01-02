import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tenantOrange = Color(0xFFF07832);
const _tenantCream = Color(0xFFFFF8EF);
const _tenantInk = Color(0xFF292521);
const _tenantMuted = Color(0xFF706A67);
const _tenantLine = Color(0xFFF0DCCB);

class TenantWorkspaceSection extends StatefulWidget {
  final String type;
  const TenantWorkspaceSection({super.key, required this.type});
  @override
  State<TenantWorkspaceSection> createState() => _TenantWorkspaceSectionState();
}

class _TenantWorkspaceSectionState extends State<TenantWorkspaceSection> {
  final _title = TextEditingController();
  final _details = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _editing = false;
  String get _key => 'nook_tenant_${widget.type.toLowerCase().replaceAll(' ', '_')}_v1';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _title.dispose(); _details.dispose(); _name.dispose();
    _phone.dispose(); _email.dispose(); super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw != null) {
      try {
        final data = jsonDecode(raw);
        if (widget.type == 'Profile') {
          final map = Map<String, dynamic>.from(data as Map);
          _name.text = map['name'] ?? '';
          _phone.text = map['phone'] ?? '';
          _email.text = map['email'] ?? '';
        } else {
          _items = (data as List).map((e) => Map<String, dynamic>.from(e)).toList();
        }
      } catch (_) {}
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveItems() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_items));
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode({
      'name': _name.text.trim(), 'phone': _phone.text.trim(),
      'email': _email.text.trim(),
    }));
    if (mounted) {
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved on this device.')));
    }
  }

  Future<void> _addRequest() async {
    if (_title.text.trim().isEmpty || _details.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please complete both fields.')));
      return;
    }
    setState(() {
      _items.insert(0, {'title': _title.text.trim(), 'details': _details.text.trim(),
        'status': 'Saved locally', 'date': DateTime.now().toIso8601String()});
      _title.clear(); _details.clear();
    });
    await _saveItems();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request saved on this device.')));
  }

  @override
  Widget build(BuildContext context) {
    final isProfile = widget.type == 'Profile';
    final isPayments = widget.type == 'Payments';
    final isBookings = widget.type == 'Bookings';
    final heading = isProfile ? 'Your profile' : isPayments ? 'Payments & receipts' : isBookings ? 'My bookings' : 'Help & requests';
    final icon = isProfile ? Icons.person_outline : isPayments ? Icons.receipt_long : isBookings ? Icons.calendar_month : Icons.support_agent;
    return Scaffold(
      backgroundColor: _tenantCream,
      appBar: AppBar(title: Text(heading), backgroundColor: _tenantCream, foregroundColor: _tenantInk),
      body: _loading ? const Center(child: CircularProgressIndicator(color: _tenantOrange))
      : ListView(padding: const EdgeInsets.all(20), children: [
        Container(padding: const EdgeInsets.all(18), decoration: BoxDecoration(
          color: _tenantInk, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            Icon(icon, color: const Color(0xFFFFB17B), size: 32),
            const SizedBox(width: 13),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(heading, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
              const SizedBox(height: 3),
              const Text('Your NOOK tenant workspace', style: TextStyle(color: Color(0xFFD8C7B8), fontSize: 12)),
            ])),
          ])),
        const SizedBox(height: 18),
        if (isProfile) ...[
          _field(_name, 'Full name', Icons.person),
          _field(_phone, 'Phone number', Icons.phone, type: TextInputType.phone),
          _field(_email, 'Email address', Icons.email, type: TextInputType.emailAddress),
          const SizedBox(height: 8),
          FilledButton(onPressed: _saveProfile, style: FilledButton.styleFrom(backgroundColor: _tenantOrange),
            child: const Text('Save profile')),
          const SizedBox(height: 10),
          const Text('Profile information is stored on this device until account sync is connected.', style: TextStyle(color: _tenantMuted, fontSize: 12)),
        ] else if (isPayments) ...[
          const Text('Payment records and receipts will appear here after your owner connects your tenancy and payment account.', style: TextStyle(color: _tenantMuted, height: 1.5)),
          const SizedBox(height: 12),
          const Card(child: ListTile(leading: Icon(Icons.lock_outline, color: _tenantOrange),
            title: Text('No payment records connected'), subtitle: Text('NOOK will not show made-up dues or receipts.'))),
        ] else ...[
          Text(isBookings ? 'Save a visit or booking request for a property you are interested in.' : 'Record a maintenance issue or question for your property manager.',
            style: const TextStyle(color: _tenantMuted, height: 1.5)),
          const SizedBox(height: 16),
          _field(_title, isBookings ? 'Property / visit title' : 'Issue title', Icons.edit_note),
          _field(_details, 'Details', Icons.notes, maxLines: 3),
          SizedBox(height: 46, child: FilledButton.icon(onPressed: _addRequest,
            style: FilledButton.styleFrom(backgroundColor: _tenantOrange),
            icon: const Icon(Icons.add), label: Text(isBookings ? 'Save booking request' : 'Save request'))),
          const SizedBox(height: 22),
          Text(isBookings ? 'Your saved requests' : 'Your saved requests',
            style: const TextStyle(color: _tenantInk, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (_items.isEmpty) const Padding(padding: EdgeInsets.all(18),
            child: Text('Nothing saved yet.', textAlign: TextAlign.center, style: TextStyle(color: _tenantMuted))),
          ..._items.map((item) => Card(color: Colors.white, child: ListTile(
            title: Text('${item['title'] ?? ''}', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('${item['details'] ?? ''}\n${item['status'] ?? ''}'),
            isThreeLine: true,
            trailing: IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () async { setState(() => _items.remove(item)); await _saveItems(); }),
          ))),
          const Text('Saved locally on this device. Sending requests to an owner or provider will be enabled with backend connection.',
            style: TextStyle(color: _tenantMuted, fontSize: 12)),
        ],
      ]),
    );
  }

  Widget _field(TextEditingController controller, String label, IconData icon,
      {TextInputType type = TextInputType.text, int maxLines = 1}) =>
    Padding(padding: const EdgeInsets.only(bottom: 12), child: TextField(
      controller: controller, keyboardType: type, maxLines: maxLines,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon, color: _tenantOrange),
        filled: true, fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _tenantLine)))));
}
