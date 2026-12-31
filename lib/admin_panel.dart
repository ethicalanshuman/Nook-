import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _o = Color(0xFFF07832), _bg = Color(0xFFFFF8EF), _ink = Color(0xFF292521), _muted = Color(0xFF706A67), _line = Color(0xFFF0DCCB);

class NookAdminScreen extends StatefulWidget {
  const NookAdminScreen({super.key});
  @override
  State<NookAdminScreen> createState() => _NookAdminScreenState();
}
class _NookAdminScreenState extends State<NookAdminScreen> {
  int tab = 0;
  final labels = const ['Overview','Properties','Users','Bookings','Finance','Reports','Settings'];
  final icons = const [Icons.dashboard,Icons.apartment,Icons.people,Icons.calendar_month,Icons.payments,Icons.flag,Icons.settings];
  final properties = <Map<String,String>>[
    {'name':'Sunrise Residency','detail':'Aarav Sharma • Jaipur • Residential','status':'Pending review'},
    {'name':'The Urban Nest PG','detail':'Riya Verma • Sikar • Hostel / PG','status':'Approved'},
    {'name':'Central Plaza Offices','detail':'Kabir Khan • Delhi • Commercial','status':'Reported'},
  ];
  final users = <Map<String,String>>[
    {'name':'Aarav Sharma','detail':'Owner account','status':'Active'},
    {'name':'Riya Verma','detail':'Owner account','status':'Active'},
    {'name':'Kabir Khan','detail':'Owner account','status':'Under review'},
    {'name':'Meera Singh','detail':'Tenant account','status':'Active'},
  ];
  final bookings = <Map<String,String>>[
    {'name':'NK-1001 • The Urban Nest PG','detail':'Tenant: Meera Singh','status':'Requested'},
    {'name':'NK-1002 • Sunrise Residency','detail':'Tenant: Dev Patel','status':'Confirmed'},
  ];

  static const _storageKey = 'nook_admin_preview_v1';

  @override
  void initState() {
    super.initState();
    _restoreRecords();
  }

  Future<void> _restoreRecords() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _restoreList(properties, data['properties']);
        _restoreList(users, data['users']);
        _restoreList(bookings, data['bookings']);
      });
    } catch (_) {
      // Keep the preview usable if cached data is unavailable.
    }
  }

  void _restoreList(List<Map<String,String>> target, dynamic value) {
    if (value is! List) return;
    target
      ..clear()
      ..addAll(value.whereType<Map>().map((row) => row.map(
        (key, item) => MapEntry(key.toString(), item.toString()))));
  }

  Future<void> _saveRecords() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode({
      'properties': properties,
      'users': users,
      'bookings': bookings,
    }));
  }

  void _changeStatus(Map<String,String> record, String value) {
    setState(() => record['status'] = value);
    _saveRecords();
  }

  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor:_bg,body:SafeArea(child:LayoutBuilder(builder:(context,c){
    final wide=c.maxWidth>=850;
    return Row(children:[
      if(wide) Container(width:240,color:Colors.white,child:Column(children:[
        const Padding(padding:EdgeInsets.fromLTRB(22,24,22,8),child:Align(alignment:Alignment.centerLeft,child:Text('NOOK',style:TextStyle(color:_o,fontSize:30,fontWeight:FontWeight.w900)))),
        const Padding(padding:EdgeInsets.only(left:22,bottom:18),child:Align(alignment:Alignment.centerLeft,child:Text('Every space. One place.',style:TextStyle(color:_muted,fontSize:11)))),
        const Divider(color:_line),
        Expanded(child:ListView(padding:const EdgeInsets.all(12),children:List.generate(labels.length,(i)=>ListTile(selected:tab==i,selectedTileColor:const Color(0xFFFFEBDD),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(12)),leading:Icon(icons[i],color:tab==i?_o:_muted),title:Text(labels[i],style:TextStyle(color:tab==i?_o:_ink,fontWeight:FontWeight.w700)),onTap:()=>setState(()=>tab=i))))),
        const Padding(padding:EdgeInsets.all(16),child:Text('ADMIN CONSOLE • Preview data',style:TextStyle(color:_muted,fontSize:10))),
      ])),
      Expanded(child:Column(children:[
        Container(color:Colors.white,padding:const EdgeInsets.symmetric(horizontal:20,vertical:15),child:Row(children:[
          if(!wide) const Text('NOOK',style:TextStyle(color:_o,fontSize:22,fontWeight:FontWeight.w900)),
          if(!wide) const SizedBox(width:12),
          Expanded(child:Text(labels[tab],style:const TextStyle(fontSize:20,fontWeight:FontWeight.w800,color:_ink))),
          const Icon(Icons.notifications_none,color:_muted),const SizedBox(width:12),
          const CircleAvatar(backgroundColor:Color(0xFFFFE5D2),child:Icon(Icons.admin_panel_settings,color:_o)),
          if(wide) const SizedBox(width:8),
          if(wide) const Text('Platform Admin',style:TextStyle(fontWeight:FontWeight.w700)),
        ])),
        Expanded(child:_body()),
        if(!wide) Container(color:Colors.white,child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:List.generate(labels.length,(i)=>TextButton.icon(onPressed:()=>setState(()=>tab=i),icon:Icon(icons[i],color:tab==i?_o:_muted,size:18),label:Text(labels[i],style:TextStyle(color:tab==i?_o:_muted,fontSize:11))))))),
      ])),
    ]);
  })));

  Widget _body()=>switch(tab){0=>_overview(),1=>_records('Property moderation','Review listings, verify details and handle reported properties.',properties),2=>_records('User accounts','Monitor owner and tenant accounts.',users),3=>_records('Booking operations','Review booking requests and resolve booking issues.',bookings),4=>_finance(),5=>_reports(),_=>_settings()};
  Widget _page(List<Widget> children)=>ListView(padding:const EdgeInsets.all(20),children:children);
  Widget _heading(String title,String sub)=>Padding(padding:const EdgeInsets.only(bottom:18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900,color:_ink)),const SizedBox(height:5),Text(sub,style:const TextStyle(color:_muted))]));
  Widget _notice()=>Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(12)),child:const Text('Preview environment: all metrics and records are sample data. Live records require the production backend and database.',style:TextStyle(color:_ink,fontSize:12)));
  Widget _overview()=>_page([
    _heading('Good morning, Admin','Your NOOK platform at a glance.'),
    Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),gradient:const LinearGradient(colors:[_o,Color(0xFFFF914D)])),child:const Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('PLATFORM OPERATIONS',style:TextStyle(color:Colors.white70,fontWeight:FontWeight.w700)),SizedBox(height:8),Text('Every space. One place.',style:TextStyle(color:Colors.white,fontSize:22,fontWeight:FontWeight.w900)),Text('Manage listings, people and platform activity.',style:TextStyle(color:Colors.white))])),Icon(Icons.apartment_rounded,color:Colors.white,size:58)])),
    const SizedBox(height:18),
    Wrap(spacing:12,runSpacing:12,children:[
      _metric('Owners','128',Icons.business),_metric('Tenants','864',Icons.people),_metric('Listings','246',Icons.home_work),_metric('Bookings','93',Icons.calendar_month),_metric('Gross payments','₹4.8L',Icons.currency_rupee),_metric('Open reports','7',Icons.flag),
    ]),
    const SizedBox(height:22),const Text('Needs your attention',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:_ink)),
    _shortcut('18 property listings','Waiting for review',Icons.pending_actions,1),
    _shortcut('11 booking requests','Recent tenant activity',Icons.event_note,3),
    _shortcut('7 user reports','Open moderation cases',Icons.report,5),
    const SizedBox(height:12),_notice(),
  ]);
  Widget _metric(String title,String value,IconData icon)=>SizedBox(width:190,child:Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:_line),borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:_o),const SizedBox(height:10),Text(value,style:const TextStyle(fontSize:25,fontWeight:FontWeight.w900,color:_ink)),Text(title,style:const TextStyle(color:_muted,fontWeight:FontWeight.w600)),const Text('Sample data',style:TextStyle(color:_muted,fontSize:10))])));
  Widget _shortcut(String title,String sub,IconData icon,int destination)=>Card(elevation:0,color:Colors.white,shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),side:const BorderSide(color:_line)),child:ListTile(leading:CircleAvatar(backgroundColor:const Color(0xFFFFF0E5),child:Icon(icon,color:_o)),title:Text(title,style:const TextStyle(fontWeight:FontWeight.w800)),subtitle:Text(sub),trailing:const Icon(Icons.chevron_right),onTap:()=>setState(()=>tab=destination)));
  Widget _records(String title,String sub,List<Map<String,String>> records)=>_page([_heading(title,sub),_notice(),const SizedBox(height:12),...records.map((r)=>Card(elevation:0,color:Colors.white,margin:const EdgeInsets.only(bottom:10),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),side:const BorderSide(color:_line)),child:ListTile(leading:const CircleAvatar(backgroundColor:Color(0xFFFFEBDD),child:Icon(Icons.domain,color:_o)),title:Text(r['name']!,style:const TextStyle(fontWeight:FontWeight.w800,color:_ink)),subtitle:Text(r['detail']!+'\nStatus: '+r['status']!,style:const TextStyle(color:_muted,height:1.5)),isThreeLine:true,trailing:PopupMenuButton<String>(onSelected:(v)=>_changeStatus(r,v),itemBuilder:(_)=>['Active','Approved','Pending review','Under review','Suspended','Rejected','Requested','Confirmed','Cancelled'].map((s)=>PopupMenuItem(value:s,child:Text(s))).toList()))))]);
  Widget _finance()=>_page([_heading('Finance overview','Payment reporting and reconciliation workspace.'),Wrap(spacing:12,runSpacing:12,children:[_metric('Collected','₹4,80,000',Icons.savings),_metric('Pending','₹72,500',Icons.hourglass_bottom),_metric('Refund queue','₹8,200',Icons.currency_exchange)]),const SizedBox(height:16),_notice(),_shortcut('Gateway connection','Not connected — configure after provider approval',Icons.account_balance,4),_shortcut('Settlement reports','Reconciliation export requires backend',Icons.receipt_long,4),_shortcut('Refund controls','Disabled until payment gateway setup',Icons.currency_exchange,4)]);
  Widget _reports()=>_page([_heading('Reports & moderation','Review complaints, listing flags and platform incidents.'),_notice(),_shortcut('Incorrect property details','Listing report • NK-LST-023 • Open',Icons.flag,5),_shortcut('Duplicate listing','Listing report • NK-LST-019 • Investigating',Icons.copy,5),_shortcut('Tenant support request','Support case • NK-SUP-011 • Open',Icons.support_agent,5)]);
  Widget _settings()=>_page([_heading('Platform settings','Operational controls for NOOK administrators.'),_shortcut('Cities & service areas','Configure supported locations',Icons.location_city,6),_shortcut('Property categories','Normal Rental and Hostel / PG',Icons.category,6),_shortcut('Staff permissions','Role-based access for support and moderation',Icons.admin_panel_settings,6),_shortcut('Terms & Privacy','Policy links and versioning — legal review required',Icons.policy,6),_shortcut('Authentication & audit log','Secure admin sign-in, MFA and action history — backend required',Icons.lock,6),_notice()]);
}
