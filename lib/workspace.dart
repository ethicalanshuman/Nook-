import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'residential_dashboard.dart';
import 'tenant_workspace.dart';
import 'nook_wordmark.dart';
import 'services_experience.dart';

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
            SizedBox(width: 142, height: 38, child: CustomPaint(painter: NookWordmarkPainter())),
            Text('Every space. One place.', style: TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w600)),
          ])),
          IconButton(onPressed: _searchTenantFeatures, tooltip: 'Search NOOK', icon: const Icon(Icons.search_rounded, color: _ink)),
          IconButton(onPressed: () => setState(() => _tab = 3), tooltip: 'Profile', icon: const CircleAvatar(backgroundColor: _ink, child: Icon(Icons.person_outline, color: _cream))),
        ]),
        const SizedBox(height: 16),
        Container(padding: const EdgeInsets.all(22), decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFF07832), Color(0xFFE96A25)]),
          boxShadow: const [BoxShadow(color: Color(0x29292521), blurRadius: 18, offset: Offset(0, 8))]),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('FIND YOUR NEXT ADDRESS', style: TextStyle(color: Color(0xFFFFF0E5), fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 1.7)),
            SizedBox(height: 12),
            Text('A space that\nfeels like yours.', style: TextStyle(color: _cream, fontSize: 28, height: 1.08, fontWeight: FontWeight.w800, letterSpacing: -.6)),
            SizedBox(height: 8),
            Text('Explore places to live, stay and work.', style: TextStyle(color: Color(0xFFFFF2E8), fontSize: 12)),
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
      const TenantWorkspaceSection(type: 'Bookings'),
      const TenantWorkspaceSection(type: 'Payments'),
      const TenantWorkspaceSection(type: 'Profile'),
    ];
    return Scaffold(backgroundColor: _cream, body: SafeArea(child: pages[_tab]), bottomNavigationBar: NavigationBar(elevation: 10, backgroundColor: Colors.white, indicatorColor: const Color(0xFFFFE5D2), labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(color: states.contains(WidgetState.selected) ? _orange : _muted, fontWeight: FontWeight.w700, fontSize: 11)), selectedIndex: _tab, onDestinationSelected: (v) => setState(() => _tab = v), destinations: const [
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


class NookDiscoverScreen extends StatefulWidget {
  final VoidCallback? onAuthRequired;
  const NookDiscoverScreen({super.key,this.onAuthRequired});
  @override State<NookDiscoverScreen> createState()=>_NookDiscoverScreenState();
}
class _NookDiscoverScreenState extends State<NookDiscoverScreen>{
  bool _loading=true;
  String? _error;
  String _query='';
  String _type='All';
  String _sort='Newest';
  List<Map<String,dynamic>> _listings=[];

  @override void initState(){super.initState();_load();}
  Future<void> _load()async{
    if(mounted)setState(()=>_loading=true);
    try{
      final result=await Supabase.instance.client.from('discover_listings')
        .select().order('created_at',ascending:false).limit(100);
      final rows=(result as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
      if(mounted)setState((){_listings=rows;_error=null;_loading=false;});
    }catch(_){
      if(mounted)setState((){_error='Listings could not be loaded. Pull to refresh and try again.';_loading=false;});
    }
  }
  List<Map<String,dynamic>> get _filtered{
    final q=_query.trim().toLowerCase();
    final items=_listings.where((p){
      final address=Map<String,dynamic>.from(p['address'] as Map? ?? {});
      final text='${p["name"]} ${p["category"]} ${address["city"]} ${address["line1"]} ${p["description"]}'.toLowerCase();
      final matchesQuery=q.isEmpty||text.contains(q);
      final mode=p['mode'].toString();
      final matchesType=_type=='All'||
        (_type=='Flats & Rooms'&&mode=='normal_rental')||
        (_type=='Hostels & PGs'&&mode=='hostel_pg')||
        (_type=='Shops & Offices'&&['shop','office','commercial'].contains(p['category'].toString().toLowerCase()));
      return matchesQuery&&matchesType;
    }).toList();
    if(_sort=='Rent: Low to High')items.sort((a,b)=>(a['starting_rent'] as num).compareTo(b['starting_rent'] as num));
    if(_sort=='Rent: High to Low')items.sort((a,b)=>(b['starting_rent'] as num).compareTo(a['starting_rent'] as num));
    return items;
  }

  void _open(Map<String,dynamic> listing)=>Navigator.push(context,MaterialPageRoute(
    builder:(_)=>NookPropertyDetailsScreen(listing:listing,onAuthRequired:widget.onAuthRequired)));

  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:_cream,
    appBar:AppBar(backgroundColor:_cream,title:const SizedBox(width:145,height:39,
      child:CustomPaint(painter:NookWordmarkPainter())),
      actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh_rounded))]),
    body:RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,30),children:[
      Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(
        color:_ink,borderRadius:BorderRadius.circular(24)),
        child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('FIND YOUR NEXT ADDRESS',style:TextStyle(color:Color(0xFFFFC49E),fontSize:10,letterSpacing:1.7,fontWeight:FontWeight.w900)),
          SizedBox(height:10),
          Text('A space that\\nfeels like yours.',style:TextStyle(color:Colors.white,fontSize:29,height:1.06,fontWeight:FontWeight.w900)),
          SizedBox(height:8),
          Text('Explore verified rental listings published on NOOK.',style:TextStyle(color:Color(0xFFE8DFD3),fontSize:12)),
        ])),
      const SizedBox(height:13),
      InkWell(
        onTap:()=>Navigator.push(context,MaterialPageRoute(
          builder:(_)=>NookServicesScreen(onAuthRequired:widget.onAuthRequired))),
        borderRadius:BorderRadius.circular(16),
        child:Container(
          padding:const EdgeInsets.all(15),
          decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),
            border:Border.all(color:_line)),
          child:Row(children:[
            Container(width:42,height:42,decoration:BoxDecoration(
              color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(13)),
              child:const Icon(Icons.handyman_outlined,color:_orange)),
            const SizedBox(width:11),
            const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text('Need help around your space?',style:TextStyle(color:_ink,fontWeight:FontWeight.w900,fontSize:13)),
              Text('Book verified electricians, plumbers, cleaners and more.',style:TextStyle(color:_muted,fontSize:10)),
            ])),
            const Icon(Icons.arrow_forward_ios_rounded,color:_orange,size:15),
          ]),
        ),
      ),
      const SizedBox(height:13),
      TextField(onChanged:(v)=>setState(()=>_query=v),decoration:InputDecoration(
        prefixIcon:const Icon(Icons.search_rounded,color:_orange),
        hintText:'Search city, area or property',
        filled:true,fillColor:Colors.white,border:OutlineInputBorder(
          borderRadius:BorderRadius.circular(15),borderSide:const BorderSide(color:_line)))),
      const SizedBox(height:13),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        for(final t in ['All','Flats & Rooms','Hostels & PGs','Shops & Offices'])
          Padding(padding:const EdgeInsets.only(right:7),child:ChoiceChip(
            label:Text(t),selected:_type==t,
            selectedColor:const Color(0xFFFFE5D2),
            onSelected:(_)=>setState(()=>_type=t))),
      ])),
      const SizedBox(height:9),
      Row(children:[
        Expanded(child:Text('${_filtered.length} published spaces',
          style:const TextStyle(color:_ink,fontSize:17,fontWeight:FontWeight.w900))),
        DropdownButton<String>(value:_sort,underline:const SizedBox.shrink(),
          items:const ['Newest','Rent: Low to High','Rent: High to Low'].map((x)=>
            DropdownMenuItem(value:x,child:Text(x,style:const TextStyle(fontSize:11)))).toList(),
          onChanged:(v){if(v!=null)setState(()=>_sort=v);}),
      ]),
      if(_loading)const Padding(padding:EdgeInsets.all(40),child:Center(child:CircularProgressIndicator(color:_orange))),
      if(!_loading&&_error!=null)Center(child:Column(children:[
        Text(_error!,textAlign:TextAlign.center,style:const TextStyle(color:_muted)),
        TextButton(onPressed:_load,child:const Text('Try again')),
      ])),
      if(!_loading&&_error==null&&_filtered.isEmpty)Container(padding:const EdgeInsets.all(28),
        decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),border:Border.all(color:_line)),
        child:const Column(children:[
          Icon(Icons.apartment_outlined,color:_orange,size:36),
          SizedBox(height:8),Text('No published listings yet',style:TextStyle(color:_ink,fontWeight:FontWeight.w900)),
          SizedBox(height:4),Text('Try another location or category. New listings appear after owner submission and NOOK review.',
            textAlign:TextAlign.center,style:TextStyle(color:_muted,fontSize:12)),
        ])),
      ..._filtered.map(_listingCard),
    ])),
  );

  Widget _listingCard(Map<String,dynamic> p){
    final address=Map<String,dynamic>.from(p['address'] as Map? ?? {});
    final city=address['city']?.toString()??'';
    final media=(p['media_urls'] as List? ?? []).whereType<String>().toList();
    final rent=(p['starting_rent'] as num?)?.toDouble()??0;
    return InkWell(onTap:()=>_open(p),borderRadius:BorderRadius.circular(18),
      child:Container(margin:const EdgeInsets.only(bottom:14),decoration:BoxDecoration(
        color:Colors.white,borderRadius:BorderRadius.circular(18),border:Border.all(color:_line)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          ClipRRect(borderRadius:const BorderRadius.vertical(top:Radius.circular(18)),
            child:AspectRatio(aspectRatio:16/9,child:media.isEmpty
              ?Container(color:const Color(0xFFFFF0E5),child:const Icon(Icons.apartment_outlined,color:_orange,size:48))
              :Image.network(media.first,fit:BoxFit.contain,errorBuilder:(_,__,___)=>
                Container(color:const Color(0xFFFFF0E5),child:const Icon(Icons.broken_image_outlined,color:_orange,size:40))))),
          Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[
              Expanded(child:Text(p['name']?.toString()??'Property',
                style:const TextStyle(color:_ink,fontSize:16,fontWeight:FontWeight.w900))),
              Text(p['mode']=='hostel_pg'?'HOSTEL / PG':(p['category']?.toString().toUpperCase()??'RENTAL'),
                style:const TextStyle(color:_orange,fontSize:9,fontWeight:FontWeight.w900)),
            ]),
            const SizedBox(height:5),
            Text([address['line1'],city].where((x)=>x!=null&&x.toString().isNotEmpty).join(', '),
              style:const TextStyle(color:_muted,fontSize:11)),
            const SizedBox(height:8),
            Row(children:[
              Expanded(child:Text(rent>0?'From ₹${rent.toStringAsFixed(0)} / month':'Contact owner for rent',
                style:const TextStyle(color:_ink,fontSize:14,fontWeight:FontWeight.w900))),
              Text(p['owner_name']?.toString()??'Owner',style:const TextStyle(color:_muted,fontSize:10)),
            ]),
          ])),
        ]),
      ));
  }
}

class NookPropertyDetailsScreen extends StatefulWidget {
  final Map<String,dynamic> listing;
  final VoidCallback? onAuthRequired;
  const NookPropertyDetailsScreen({super.key,required this.listing,this.onAuthRequired});
  @override State<NookPropertyDetailsScreen> createState()=>_NookPropertyDetailsScreenState();
}
class _NookPropertyDetailsScreenState extends State<NookPropertyDetailsScreen>{
  bool _saved=false,_saving=false;
  @override void initState(){super.initState();_checkSaved();}
  Map<String,dynamic> get p=>widget.listing;
  List<String> get images=>(p['media_urls'] as List? ?? []).whereType<String>().toList();
  void _loginRequired(){
    showDialog<void>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Sign in to continue'),
      content:const Text('Save, enquiry and visit requests need a signed-in NOOK tenant account.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Not now')),
        FilledButton(onPressed:(){Navigator.pop(c);widget.onAuthRequired?.call();},
          style:FilledButton.styleFrom(backgroundColor:_orange),child:const Text('Tenant login'))],
    ));
  }
  Future<void> _checkSaved()async{
    final user=Supabase.instance.client.auth.currentUser;
    if(user==null)return;
    try{
      final r=await Supabase.instance.client.from('saved_properties')
        .select('property_id').eq('property_id',p['id']).eq('user_id',user.id).maybeSingle();
      if(mounted)setState(()=>_saved=r!=null);
    }catch(_){}
  }
  Future<void> _toggleSaved()async{
    final client=Supabase.instance.client,user=Supabase.instance.client.auth.currentUser;
    if(user==null){_loginRequired();return;}
    setState(()=>_saving=true);
    try{
      if(_saved){
        await client.from('saved_properties').delete().eq('property_id',p['id']).eq('user_id',user.id);
        if(mounted)setState(()=>_saved=false);
      }else{
        await client.from('saved_properties').insert({'property_id':p['id'],'user_id':user.id});
        if(mounted)setState(()=>_saved=true);
      }
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not update saved properties.')));
    }finally{if(mounted)setState(()=>_saving=false);}
  }
  Future<String?> _messageDialog(String title,String hint)async{
    final c=TextEditingController();
    final result=await showDialog<String>(context:context,builder:(ctx)=>AlertDialog(
      title:Text(title),content:TextField(controller:c,maxLines:4,
        decoration:InputDecoration(hintText:hint,border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)))),
      actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,c.text.trim()),style:FilledButton.styleFrom(backgroundColor:_orange),child:const Text('Submit'))],
    ));
    c.dispose();return result;
  }
  Future<void> _enquire()async{
    if(Supabase.instance.client.auth.currentUser==null){_loginRequired();return;}
    final message=await _messageDialog('Send enquiry','Tell the owner what you would like to know.');
    if(message==null)return;
    try{
      await Supabase.instance.client.functions.invoke('nook-marketplace',body:{
        'action':'create_enquiry','property_id':p['id'],'message':message,'preferred_contact':'in_app',
      });
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enquiry sent to the property owner.')));
    }on FunctionException catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Enquiry failed: ${e.details}')));
    }
  }
  Future<void> _visit()async{
    if(Supabase.instance.client.auth.currentUser==null){_loginRequired();return;}
    final date=await showDatePicker(context:context,firstDate:DateTime.now().add(const Duration(days:1)),
      lastDate:DateTime.now().add(const Duration(days:60)),initialDate:DateTime.now().add(const Duration(days:2)));
    if(date==null)return;
    final time=await showTimePicker(context:context,initialTime:const TimeOfDay(hour:11,minute:0));
    if(time==null)return;
    final requested=DateTime(date.year,date.month,date.day,time.hour,time.minute);
    if(requested.isBefore(DateTime.now().add(const Duration(hours:1)))){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Choose a visit time at least one hour from now.')));
      return;
    }
    final message=await _messageDialog('Visit note','Add a short message for the owner (optional).')??'';
    try{
      await Supabase.instance.client.functions.invoke('nook-marketplace',body:{
        'action':'request_visit','property_id':p['id'],'requested_at':requested.toIso8601String(),'message':message,
      });
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Visit request sent. The owner will confirm the time.')));
    }on FunctionException catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Visit request failed: ${e.details}')));
    }
  }
  @override Widget build(BuildContext context){
    final address=Map<String,dynamic>.from(p['address'] as Map? ?? {});
    final rent=(p['starting_rent'] as num?)?.toDouble()??0;
    final amenities=(p['amenities'] as List? ?? []).whereType<String>().toList();
    return Scaffold(backgroundColor:_cream,
      appBar:AppBar(backgroundColor:_cream,title:const Text('Property details'),
        actions:[IconButton(onPressed:_toggleSaved,icon:Icon(_saved?Icons.bookmark:Icons.bookmark_border,color:_orange))]),
      bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.all(14),child:Row(children:[
        Expanded(child:OutlinedButton(onPressed:_enquire,child:const Text('Enquire'))),
        const SizedBox(width:10),Expanded(child:FilledButton(onPressed:_visit,
          style:FilledButton.styleFrom(backgroundColor:_orange),child:const Text('Book a visit'))),
      ]))),
      body:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,100),children:[
        if(images.isEmpty)AspectRatio(aspectRatio:16/9,child:Container(
          decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(18)),
          child:const Icon(Icons.apartment_outlined,color:_orange,size:54)))
        else SizedBox(
          height:230,
          child:PageView(
            children:images.map<Widget>((url){
              return Padding(
                padding:const EdgeInsets.only(right:7),
                child:ClipRRect(
                  borderRadius:BorderRadius.circular(17),
                  child:Image.network(
                    url,
                    fit:BoxFit.contain,
                    errorBuilder:(_,__,___)=>Container(
                      color:const Color(0xFFFFF0E5),
                      child:const Icon(Icons.broken_image_outlined,color:_orange),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height:18),
        Text(p['name']?.toString()??'Property',style:const TextStyle(color:_ink,fontSize:24,fontWeight:FontWeight.w900)),
        const SizedBox(height:5),
        Text([address['line1'],address['city']].where((x)=>x!=null&&x.toString().isNotEmpty).join(', '),
          style:const TextStyle(color:_muted,fontSize:12)),
        const SizedBox(height:10),
        Text(rent>0?'Starting from ₹${rent.toStringAsFixed(0)} / month':'Contact owner for rent',
          style:const TextStyle(color:_orange,fontSize:20,fontWeight:FontWeight.w900)),
        const Divider(height:28),
        Text(p['description']?.toString()??'',style:const TextStyle(color:_ink,fontSize:13,height:1.5)),
        const SizedBox(height:18),
        Wrap(spacing:9,runSpacing:9,children:[
          if(p['bedrooms']!=null)_detailPill(Icons.bed_outlined,'${p["bedrooms"]} bedrooms'),
          if(p['bathrooms']!=null)_detailPill(Icons.bathtub_outlined,'${p["bathrooms"]} bathrooms'),
          if(p['area_sqft']!=null)_detailPill(Icons.square_foot,'${p["area_sqft"]} sq ft'),
          if(p['furnished_status']!=null)_detailPill(Icons.chair_outlined,p['furnished_status'].toString().replaceAll('_',' ')),
        ]),
        if(amenities.isNotEmpty)...[
          const SizedBox(height:20),const Text('Amenities',style:TextStyle(color:_ink,fontSize:17,fontWeight:FontWeight.w900)),
          const SizedBox(height:9),Wrap(spacing:8,runSpacing:8,children:amenities.map((x)=>Chip(
            label:Text(x),backgroundColor:Colors.white,side:const BorderSide(color:_line))).toList()),
        ],
        const SizedBox(height:20),
        Text('Listed by ${p["owner_name"]??"Property owner"}',style:const TextStyle(color:_muted,fontSize:12)),
        if((p['security_deposit'] as num?)!=null)
          Text('Security deposit: ₹${(p['security_deposit'] as num).toStringAsFixed(0)}',
            style:const TextStyle(color:_muted,fontSize:12)),
      ]),
    );
  }
  Widget _detailPill(IconData icon,String text)=>Container(
    padding:const EdgeInsets.symmetric(horizontal:10,vertical:8),
    decoration:BoxDecoration(color:Colors.white,border:Border.all(color:_line),borderRadius:BorderRadius.circular(12)),
    child:Row(mainAxisSize:MainAxisSize.min,children:[Icon(icon,color:_orange,size:16),const SizedBox(width:5),
      Text(text,style:const TextStyle(color:_ink,fontSize:10,fontWeight:FontWeight.w700))]),
  );
}
