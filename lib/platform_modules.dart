import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _orange = Color(0xFFF07832);
const _cream = Color(0xFFFFF8EF);
const _ink = Color(0xFF292521);
const _muted = Color(0xFF706A67);
const _line = Color(0xFFF0DCCB);

class NookPlatformModules extends StatefulWidget {
  const NookPlatformModules({super.key});

  @override
  State<NookPlatformModules> createState() => _NookPlatformModulesState();
}

class _NookPlatformModulesState extends State<NookPlatformModules> {
  int _tab = 0;
  final _listings = <String>[];
  final _serviceRequests = <String>[];
  static const _storageKey = 'nook_platform_workspace_v1';

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _listings
          ..clear()
          ..addAll((data['listings'] as List? ?? const []).whereType<String>());
        _serviceRequests
          ..clear()
          ..addAll((data['serviceRequests'] as List? ?? const []).whereType<String>());
      });
    } catch (_) {
      // A damaged local cache must not block the workspace.
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode({
      'listings': _listings,
      'serviceRequests': _serviceRequests,
    }));
  }

  Future<void> _addItem(String title, String hint, List<String> target) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _cream,
        title: Text(title, style: const TextStyle(color: _ink)),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _orange),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && value.isNotEmpty) {
      setState(() => target.insert(0, value));
      await _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [_discover(), _services(), _intelligence(), _admin()];
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _cream,
        foregroundColor: _ink,
        title: const Text('NOOK ecosystem', style: TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: SafeArea(child: pages[_tab]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFFFE5D2),
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.explore_outlined), label: 'Discover'),
          NavigationDestination(icon: Icon(Icons.handyman_outlined), label: 'Services'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), label: 'Intelligence'),
          NavigationDestination(icon: Icon(Icons.admin_panel_settings_outlined), label: 'Admin'),
        ],
      ),
    );
  }

  Widget _page(String title, String subtitle, List<Widget> children) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 16, 18, 30),
    children: [
      Text(title, style: const TextStyle(color: _ink, fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -.6)),
      const SizedBox(height: 5),
      Text(subtitle, style: const TextStyle(color: _muted, fontSize: 12)),
      const SizedBox(height: 18),
      ...children,
    ],
  );

  Widget _tile(String title, String detail, IconData icon, {VoidCallback? onTap, String? tag}) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: _line)),
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      leading: Container(
        width: 42, height: 42,
        decoration: BoxDecoration(color: const Color(0xFFFFF0E5), borderRadius: BorderRadius.circular(13)),
        child: Icon(icon, color: _orange),
      ),
      title: Text(title, style: const TextStyle(color: _ink, fontWeight: FontWeight.w800, fontSize: 13)),
      subtitle: Text(detail, style: const TextStyle(color: _muted, fontSize: 11)),
      trailing: tag != null
          ? Text(tag, style: const TextStyle(color: _orange, fontSize: 9, fontWeight: FontWeight.w900))
          : const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: _muted),
      onTap: onTap,
    ),
  );

  Widget _discover() => _page('NOOK Discover', 'A discovery and lead workspace for rental and business spaces.', [
    _tile('Property listings', 'Rooms, flats, houses, hostels, PGs, shops and offices', Icons.apartment_rounded, onTap: () => _addItem('Add listing note', 'Property name, area and type', _listings)),
    _tile('Listing drafts', '${_listings.length} locally saved draft notes', Icons.edit_note_rounded, tag: 'DRAFTS'),
    if (_listings.isNotEmpty) ..._listings.map((item) => _tile(item, 'Local draft • publication is not enabled', Icons.description_outlined)),
    _tile('Enquiries & visit requests', 'Track interested people and requested visits', Icons.event_available_outlined, tag: 'WORKSPACE'),
    _tile('Lead pipeline', 'New enquiry → contacted → visit → application → outcome', Icons.filter_alt_outlined, tag: 'WORKSPACE'),
    _tile('Saved searches & alerts', 'Search preferences and matching-listing alerts', Icons.notifications_active_outlined, tag: 'PLANNED'),
    _tile('Trust & listing checks', 'Identity, freshness, duplicate and scam review', Icons.verified_user_outlined, tag: 'PLANNED'),
  ]);

  Widget _services() => _page('NOOK Services', 'A service-provider marketplace for property owners and tenants.', [
    _tile('Find a professional', 'Electrician, plumber, cleaner, painter and repairs', Icons.search_rounded, onTap: () => _addItem('Request a service', 'Describe the service you need', _serviceRequests)),
    _tile('My service requests', '${_serviceRequests.length} locally saved requests', Icons.assignment_outlined, tag: 'REQUESTS'),
    if (_serviceRequests.isNotEmpty) ..._serviceRequests.map((item) => _tile(item, 'Saved request • provider dispatch is not connected', Icons.handyman_outlined)),
    _tile('Verified providers', 'Provider profiles, service areas, ratings and documents', Icons.verified_outlined, tag: 'PLANNED'),
    _tile('Bookings & dispatch', 'Assignment, appointment, status and completion evidence', Icons.calendar_month_outlined, tag: 'PLANNED'),
    _tile('Payments, refunds & disputes', 'Service settlement and support workflows', Icons.receipt_long_outlined, tag: 'PLANNED'),
  ]);

  Widget _intelligence() => _page('NOOK Intelligence', 'Shared insights and assistance across the NOOK platform.', [
    _tile('Owner briefing', 'Collections, occupancy, expenses and urgent tasks', Icons.summarize_outlined, tag: 'INSIGHTS'),
    _tile('Collections & anomaly signals', 'Late dues, unusual bills and payment patterns', Icons.query_stats_rounded, tag: 'INSIGHTS'),
    _tile('Maintenance prioritisation', 'Ageing complaints, urgency and follow-up reminders', Icons.priority_high_rounded, tag: 'INSIGHTS'),
    _tile('Discover recommendations', 'Listing quality, lead priority and matching suggestions', Icons.auto_awesome_outlined, tag: 'PLANNED'),
    _tile('Document assistance', 'Extract key fields with human review before saving', Icons.document_scanner_outlined, tag: 'PLANNED'),
    _tile('Human approval required', 'No automatic payment approval, refunds, signatures or permission changes', Icons.gpp_good_outlined, tag: 'SAFETY'),
  ]);

  Widget _admin() => _page('NOOK Admin', 'Internal company operations. This preview is not an authenticated admin console.', [
    _tile('User & access management', 'Owners, tenants, staff, providers and role permissions', Icons.manage_accounts_outlined, tag: 'NOT CONNECTED'),
    _tile('Listings & provider moderation', 'Verification queues, reports and takedown review', Icons.fact_check_outlined, tag: 'NOT CONNECTED'),
    _tile('Subscriptions & billing', 'Plans, invoices, payment status and account support', Icons.credit_card_outlined, tag: 'NOT CONNECTED'),
    _tile('Support & grievances', 'Tickets, escalation, incidents and resolution tracking', Icons.support_agent_rounded, tag: 'NOT CONNECTED'),
    _tile('Platform metrics', 'Users, occupancy, leads, services and revenue reporting', Icons.analytics_outlined, tag: 'NOT CONNECTED'),
    Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: const Color(0xFFFFEBDD), borderRadius: BorderRadius.circular(15), border: Border.all(color: _line)),
      child: const Text('Security note: admin access must be protected by server-side authentication and role-based authorization before this console is used with real accounts.', style: TextStyle(color: _ink, fontSize: 12, height: 1.4)),
    ),
  ]);
}
