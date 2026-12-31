import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'nook_wordmark.dart';
import 'platform_modules.dart';
const _o=Color(0xFFF07832), _bg=Color(0xFFFFF8EF), _ink=Color(0xFF292521), _muted=Color(0xFF706A67), _line=Color(0xFFF0DCCB);

class ResidentialOwnerDashboard extends StatefulWidget {
 const ResidentialOwnerDashboard({super.key});
 @override State<ResidentialOwnerDashboard> createState()=>_ResidentialOwnerDashboardState();
}
class _ResidentialOwnerDashboardState extends State<ResidentialOwnerDashboard>{
 int tab=0;
 bool _loading=true;
 final properties=<Map<String,String>>[], tenants=<Map<String,String>>[], requests=<Map<String,String>>[], complaints=<Map<String,String>>[], payments=<Map<String,String>>[], advances=<Map<String,String>>[], announcements=<Map<String,String>>[];
 static const _storageKey='nook_owner_workspace_v1';
 @override void initState(){super.initState();_restoreWorkspace();}
 Future<void> _restoreWorkspace()async{
  try{
   final prefs=await SharedPreferences.getInstance();
   final raw=prefs.getString(_storageKey);
   if(raw!=null){
    final data=jsonDecode(raw) as Map<String,dynamic>;
    void restore(String key,List<Map<String,String>> target){
     final values=data[key];
     if(values is List){target.addAll(values.whereType<Map>().map((e)=>e.map((k,v)=>MapEntry(k.toString(),v.toString()))));}
    }
    restore('properties',properties);restore('tenants',tenants);
    restore('requests',requests);restore('complaints',complaints);
    restore('payments',payments);restore('advances',advances);
    restore('announcements',announcements);
   }
  }catch(_){/* Keep the dashboard usable if a local cache is damaged. */}
  if(mounted)setState(()=>_loading=false);
 }
 Future<void> _saveWorkspace()async{
  final prefs=await SharedPreferences.getInstance();
  await prefs.setString(_storageKey,jsonEncode({
   'properties':properties,'tenants':tenants,'requests':requests,
   'complaints':complaints,'payments':payments,'advances':advances,
   'announcements':announcements,
  }));
 }
 void _changed(){if(mounted)setState((){});_saveWorkspace();}
 void searchFeatures()=>showSearch(context:context,delegate:_NookFeatureSearch(open));
 void open(String title)=>Navigator.push(context,MaterialPageRoute(builder:(_)=>_FeaturePage(title:title,properties:properties,tenants:tenants,requests:requests,complaints:complaints,payments:payments,advances:advances,announcements:announcements,changed:_changed)));
 @override Widget build(BuildContext context)=>Scaffold(backgroundColor:_bg,body:_loading?const Center(child:CircularProgressIndicator(color:_o)):SafeArea(child:switch(tab){0=>home(),1=>propertiesPage(),2=>financePage(),3=>operationsPage(),_=>profile()}),bottomNavigationBar:NavigationBar(backgroundColor:Colors.white,indicatorColor:const Color(0xFFFFE5D2),labelTextStyle:WidgetStateProperty.resolveWith((states)=>TextStyle(color:states.contains(WidgetState.selected)?_o:_muted,fontWeight:FontWeight.w700,fontSize:10)),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.grid_view_rounded),label:'Home'),NavigationDestination(icon:Icon(Icons.apartment_rounded),label:'Properties'),NavigationDestination(icon:Icon(Icons.payments_outlined),label:'Finance'),NavigationDestination(icon:Icon(Icons.tune_rounded),label:'Operations'),NavigationDestination(icon:Icon(Icons.person_outline),label:'Profile')]));
 Widget _sectionHeader(String title,String subtitle)=>Padding(padding:const EdgeInsets.only(bottom:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:_ink,fontSize:25,fontWeight:FontWeight.w900,letterSpacing:-.6)),const SizedBox(height:5),Text(subtitle,style:const TextStyle(color:_muted,fontSize:12))]));
 Widget _moduleTile(String title,String subtitle,IconData icon,VoidCallback action)=>Container(margin:const EdgeInsets.only(bottom:10),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:_line)),child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:14,vertical:5),leading:Container(width:42,height:42,decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:_o)),title:Text(title,style:const TextStyle(color:_ink,fontWeight:FontWeight.w800,fontSize:13)),subtitle:Text(subtitle,style:const TextStyle(color:_muted,fontSize:11)),trailing:const Icon(Icons.arrow_forward_ios_rounded,size:15,color:_muted),onTap:action));
 Widget propertiesPage()=>ListView(padding:const EdgeInsets.fromLTRB(18,18,18,28),children:[_sectionHeader('Properties','Manage every rental space from one place.'),Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xFFFFEBDD),borderRadius:BorderRadius.circular(18)),child:Row(children:[const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Your portfolio',style:TextStyle(color:_ink,fontWeight:FontWeight.w800,fontSize:16)),SizedBox(height:4),Text('Add properties, organise units and track occupancy.',style:TextStyle(color:_muted,fontSize:11))])),FilledButton.icon(onPressed:()=>open('Add Property'),style:FilledButton.styleFrom(backgroundColor:_o),icon:const Icon(Icons.add,size:17),label:const Text('Add'))])),const SizedBox(height:16),_moduleTile('All properties','${properties.length} properties in your portfolio',Icons.apartment,()=>open('Add Property')),_moduleTile('Units & availability','Rooms, flats, beds and vacant spaces',Icons.meeting_room,()=>open('Property Units')),_moduleTile('Tenant directory','${tenants.length} active tenant records',Icons.groups_rounded,()=>open('Tenant List')),_moduleTile('Joining requests','Review and approve tenant requests',Icons.person_add_alt_1,()=>open('New Tenant'))]);
 Widget financePage()=>ListView(padding:const EdgeInsets.fromLTRB(18,18,18,28),children:[_sectionHeader('Finance','Bills, rent collection and payment records.'),_moduleTile('Make Bill','Create monthly rent + electricity bills',Icons.receipt_long,()=>open('Make Bill')),_moduleTile('Pending Rent','Track outstanding tenant dues',Icons.pending_actions,()=>open('Pending Rent')),_moduleTile('Recent Payments','Review tenant payment submissions',Icons.payments_outlined,()=>open('Recent Payments')),_moduleTile('Monthly Rent','View month-wise income history',Icons.calendar_month,()=>open('Monthly Rent')),_moduleTile('Advance Payments','Record and adjust tenant advances',Icons.account_balance_wallet,()=>open('Advance Payment'))]);
 Widget operationsPage()=>ListView(padding:const EdgeInsets.fromLTRB(18,18,18,28),children:[_sectionHeader('Operations','Daily tenant communication and property operations.'),_moduleTile('Tenant management','Tenant details, units and status',Icons.people_alt,()=>open('Tenant List')),_moduleTile('Complaints & maintenance','Review and track reported issues',Icons.handyman,()=>open('Complaints')),_moduleTile('Announcements','Prepare updates for your tenants',Icons.campaign,()=>open('Announcement')),_moduleTile('Notifications','Activity and important reminders',Icons.notifications_active,()=>open('Notifications')),_moduleTile('Documents & agreements','Keep rental documents organised',Icons.folder_copy,()=>open('Documents')),_moduleTile('NOOK ecosystem','Discover, Services, Intelligence and Admin workspaces',Icons.apps_rounded,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const NookPlatformModules()))) ]);
 Widget home()=>ListView(padding:const EdgeInsets.fromLTRB(18,12,18,28),children:[
 Row(children:[
  Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
   const SizedBox(width:158,height:42,child:CustomPaint(painter:NookWordmarkPainter())),
   const Text('PROPERTY MANAGEMENT',style:TextStyle(color:_muted,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:1.8))
  ])),
  IconButton(onPressed:()=>open('Notifications'),icon:const Icon(Icons.notifications_none_rounded,color:_ink)),
  IconButton(onPressed:()=>setState(()=>tab=1),icon:const CircleAvatar(radius:21,backgroundColor:Color(0xFF292521),child:Icon(Icons.person_outline,color:Color(0xFFFFF8EF),size:21)))
 ]),
 const SizedBox(height:16),
 Material(color:Colors.white,borderRadius:BorderRadius.circular(16),child:InkWell(onTap:searchFeatures,borderRadius:BorderRadius.circular(16),child:Container(padding:const EdgeInsets.symmetric(horizontal:15,vertical:15),decoration:BoxDecoration(borderRadius:BorderRadius.circular(16),border:Border.all(color:_line)),child:const Row(children:[Icon(Icons.search_rounded,color:_muted,size:21),SizedBox(width:11),Expanded(child:Text('Search any feature or action',style:TextStyle(color:_muted,fontSize:13))),Text('SEARCH',style:TextStyle(color:_o,fontSize:8,fontWeight:FontWeight.w900,letterSpacing:1))])))),
 const SizedBox(height:18),
 Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(
  color:const Color(0xFFFFEBDD),borderRadius:BorderRadius.circular(24),
  gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFFFFE8D7),Color(0xFFFFF5EC)]),
  border:Border.all(color:const Color(0xFFF4D2B8)),
  boxShadow:[BoxShadow(color:Color(0x14F07832),blurRadius:18,offset:Offset(0,7))]),
  child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Row(children:[const Expanded(child:Text('OWNER OVERVIEW',style:TextStyle(color:_muted,fontSize:10,fontWeight:FontWeight.w800,letterSpacing:1.8))),Container(padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),decoration:BoxDecoration(color:Color(0xFFFFD8BC),borderRadius:BorderRadius.circular(20)),child:const Text('MY PORTFOLIO',style:TextStyle(color:_o,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:1)))]),
   const SizedBox(height:13),
   const Text('Your spaces,\nin control.',style:TextStyle(color:_ink,fontSize:27,height:1.08,fontWeight:FontWeight.w800,letterSpacing:-.7)),
   const SizedBox(height:19),
   Row(children:[
    Expanded(child:_portfolioMetric('PROPERTIES',properties.length.toString())),
    Container(width:1,height:38,color:Color(0x33F07832),margin:const EdgeInsets.symmetric(horizontal:12)),
    Expanded(child:_portfolioMetric('TENANTS',tenants.length.toString())),
    Container(width:1,height:38,color:Color(0x33FFF8EF),margin:const EdgeInsets.symmetric(horizontal:12)),
    Expanded(child:_portfolioMetric('REQUESTS',requests.where((e)=>e['status']=='Pending approval').length.toString()))
   ])
  ])
 ),
 const SizedBox(height:24),
 Row(children:[const Expanded(child:Text('Financial workspace',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:_ink,letterSpacing:-.4))),Text('OVERVIEW',style:TextStyle(color:_muted,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:1.4))]),
 const SizedBox(height:12),
 GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:12,mainAxisSpacing:12,childAspectRatio:1.08,children:[
 square('Recent Payments',Icons.payments_outlined,()=>open('Recent Payments')),
 square('Monthly Rent',Icons.currency_rupee_rounded,()=>open('Monthly Rent')),
 square('Pending Rent',Icons.pending_actions_rounded,()=>open('Pending Rent')),
 square('Make Bill',Icons.receipt_long_rounded,()=>open('Make Bill'),badge:tenants.where((t)=>t['billMonth']!='${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2,'0')}').length)
 ]),
 const SizedBox(height:22),
 Row(children:[const Expanded(child:Text('Property operations',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:_ink,letterSpacing:-.4))),Text('QUICK ACCESS',style:TextStyle(color:_muted,fontSize:9,fontWeight:FontWeight.w800,letterSpacing:1.2))]),
 const SizedBox(height:12),
 GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:10,mainAxisSpacing:10,childAspectRatio:3.0,children:[
 compact('New Tenant',Icons.person_add_alt_1,requests.where((e)=>e['status']=='Pending approval').length,()=>open('New Tenant')),
 compact('Complaints',Icons.support_agent,complaints.length,()=>open('Complaints')),
 compact('Tenant List',Icons.groups_2,tenants.length,()=>open('Tenant List')),
 compact('Advance Payment',Icons.account_balance_wallet,null,()=>open('Advance Payment')),
 compact('Announcement',Icons.campaign,null,()=>open('Announcement')),
 compact('Add Property',Icons.add_home_work,null,()=>open('Add Property'))
 ])
 ]);
 Widget _portfolioMetric(String label,String value)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
  Text(value,style:const TextStyle(color:_ink,fontSize:23,fontWeight:FontWeight.w800)),
  const SizedBox(height:3),Text(label,style:const TextStyle(color:_muted,fontSize:8,fontWeight:FontWeight.w700,letterSpacing:1))
 ]);
 Widget square(String s,IconData i,VoidCallback f,{int? badge})=>Material(
  color:Colors.white,borderRadius:BorderRadius.circular(20),
  child:InkWell(onTap:f,borderRadius:BorderRadius.circular(20),child:Container(
   padding:const EdgeInsets.all(15),
   decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),border:Border.all(color:const Color(0xFFE9DED3)),boxShadow:const [BoxShadow(color:Color(0x0D292521),blurRadius:13,offset:Offset(0,5))]),
   child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
    Row(children:[Container(width:42,height:42,decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(14)),child:Icon(i,color:_o,size:22)),const Spacer(),if(badge!=null&&badge>0)Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:4),decoration:BoxDecoration(color:_o,borderRadius:BorderRadius.circular(20)),child:Text(badge>99?'99+':badge.toString(),style:const TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w900)))]),
    Row(children:[Expanded(child:Text(s,style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800,color:_ink))),const Icon(Icons.arrow_outward_rounded,color:_muted,size:17)])
   ])
  ))
 );
 Widget compact(String s,IconData i,int? n,VoidCallback f)=>Material(
  color:Colors.white,borderRadius:BorderRadius.circular(14),
  child:InkWell(onTap:f,borderRadius:BorderRadius.circular(14),child:Container(
   padding:const EdgeInsets.symmetric(horizontal:11,vertical:9),
   decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),border:Border.all(color:_line)),
   child:Row(children:[Icon(i,color:_o,size:17),const SizedBox(width:7),Expanded(child:Text(s,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:_ink))),if(n!=null)Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:3),decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(8)),child:Text(n.toString(),style:const TextStyle(fontSize:10,fontWeight:FontWeight.w900,color:_o)))])
  ))
 );
 Widget profile()=>ListView(padding:const EdgeInsets.all(20),children:[const Text('Owner Profile',style:TextStyle(fontSize:25,fontWeight:FontWeight.w800,color:_ink)),const SizedBox(height:20),const Center(child:CircleAvatar(radius:42,backgroundColor:Color(0xFFFFE5D2),child:Icon(Icons.person,color:_o,size:42))),const SizedBox(height:16),_profileRow(Icons.badge_outlined,'Full name','Add after account setup'),_profileRow(Icons.phone_outlined,'Mobile number','Not connected'),_profileRow(Icons.email_outlined,'Email address','Not connected'),_profileRow(Icons.fingerprint,'Owner UID','Generated after backend registration'),_profileRow(Icons.home_work_outlined,'Properties',properties.length.toString()),_profileRow(Icons.groups_outlined,'Active tenants',tenants.length.toString()),const Text('Profile details are demo placeholders until account and database integration.',style:TextStyle(color:_muted,fontSize:12))]);
 Widget _profileRow(IconData i,String title,String value)=>Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(15),border:Border.all(color:_line)),child:Row(children:[Icon(i,color:_o),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(fontSize:11,color:_muted)),Text(value,style:const TextStyle(fontWeight:FontWeight.w700,color:_ink))]))]));
}

class _FeaturePage extends StatefulWidget{
 final String title; final List<Map<String,String>> properties,tenants,requests,complaints,payments,advances,announcements; final VoidCallback changed;
 const _FeaturePage({required this.title,required this.properties,required this.tenants,required this.requests,required this.complaints,required this.payments,required this.advances,required this.announcements,required this.changed});
 @override State<_FeaturePage> createState()=>_FeaturePageState();
}
class _FeaturePageState extends State<_FeaturePage>{
 int _billTab = 0;
 final TextEditingController _tenantSearch = TextEditingController();
 @override
 void dispose() { _tenantSearch.dispose(); super.dispose(); }
 Future<String?> ask(String title,String hint,{bool number=false})async{final c=TextEditingController();final v=await showDialog<String>(context:context,builder:(x)=>AlertDialog(title:Text(title),content:TextField(controller:c,keyboardType:number?TextInputType.number:TextInputType.text,decoration:InputDecoration(hintText:hint)),actions:[TextButton(onPressed:()=>Navigator.pop(x),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(x,c.text.trim()),child:const Text('Save'))]));c.dispose();return v;}
 @override Widget build(BuildContext context){return Scaffold(backgroundColor:_bg,appBar:AppBar(backgroundColor:_bg,title:Text(widget.title)),floatingActionButton:fab(),body:content());}
 Widget? fab(){switch(widget.title){case 'Add Property':return FloatingActionButton.extended(onPressed:addProperty,backgroundColor:_o,foregroundColor:Colors.white,label:const Text('Add property'),icon:const Icon(Icons.add));case 'Announcement':return FloatingActionButton.extended(onPressed:announcement,backgroundColor:_o,foregroundColor:Colors.white,label:const Text('Create announcement'),icon:const Icon(Icons.send));case 'Advance Payment':return FloatingActionButton.extended(onPressed:advance,backgroundColor:_o,foregroundColor:Colors.white,label:const Text('Add advance'),icon:const Icon(Icons.add));default:return null;}}
 List<Map<String,String>> records(){switch(widget.title){case 'New Tenant':return widget.requests;case 'Complaints':return widget.complaints;case 'Tenant List':return widget.tenants;case 'Advance Payment':return widget.advances;case 'Announcement':return widget.announcements;case 'Add Property':return widget.properties;case 'Recent Payments':return widget.payments;case 'Pending Rent':return widget.tenants.where((e)=>e['due']!='0').toList();default:return [];}}
 Widget content(){if(widget.title=='Make Bill')return makeBill();if(widget.title=='Monthly Rent')return income();final rows=records();return ListView(padding:const EdgeInsets.all(16),children:[if(widget.title=='New Tenant')const Text('Joining-code requests for owner review.',style:TextStyle(color:_muted)),if(widget.title=='Announcement')const Text('Send an update to all tenants. WhatsApp API setup is required for delivery.',style:TextStyle(color:_muted)),if(rows.isEmpty)empty('No '+widget.title.toLowerCase()+' yet'),...rows.map(record)]);}
 Widget record(Map<String,String> e)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:_line)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(e['name']??e['title']??'Record',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)),if(e['unit']!=null)Text('Flat '+e['unit']!+' • UID: '+(e['uid']??'Pending backend UID'),style:const TextStyle(color:_muted,fontSize:12)),if(e['detail']!=null)Text(e['detail']!,style:const TextStyle(color:_muted)),if(e['attachment']!=null&&e['attachment']!='No attachment')Text('📎 '+e['attachment']!,style:const TextStyle(color:_o,fontSize:12)),if(e['amount']!=null)Text('₹'+e['amount']!,style:const TextStyle(color:_o,fontWeight:FontWeight.w800)),if(e['status']!=null)Text(e['status']!,style:const TextStyle(color:_o)),if(widget.title=='New Tenant'&&e['status']=='Pending approval')Wrap(children:[TextButton(onPressed:(){e['status']='Rejected';setState((){});},child:const Text('Reject')),FilledButton(onPressed:()async{final unit=await ask('Assign flat number','e.g. 101');if(unit==null||unit.isEmpty)return;final rent=await ask('Monthly rent','Amount in ₹',number:true);if(rent==null||rent.isEmpty)return;widget.tenants.add({'name':e['name']??'Tenant','unit':unit,'rent':rent,'due':rent,'uid':'Pending backend UID','phone':e['phone']??'','meter':'0','rate':'8','advance':'0'});e['unit']=unit;e['status']='Approved – demo';setState((){});widget.changed();},child:const Text('Approve & assign flat'))]),if(widget.title=='Recent Payments'&&e['status']=='Submitted')Wrap(children:[TextButton(onPressed:(){e['status']='Declined';setState((){});},child:const Text('Decline')),FilledButton(onPressed:(){e['status']='Approved';setState((){});},child:const Text('Approve'))])]));
 Widget makeBill()=>ListView(padding:const EdgeInsets.all(16),children:[
  const Text('Create and review monthly tenant bills.',
    style:TextStyle(color:_muted)),
  const SizedBox(height:14),
  Container(padding:const EdgeInsets.all(4),
    decoration:BoxDecoration(color:const Color(0xFFF1E7DE),
      borderRadius:BorderRadius.circular(14)),
    child:Row(children:[
      Expanded(child:_billTabButton('Auto-Created / Pending',0)),
      Expanded(child:_billTabButton('Manual',1)),
    ])),
  const SizedBox(height:16),
  if(_billTab==0)...[
    const Text('PENDING BILL LIST',
      style:TextStyle(color:_muted,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2)),
    const SizedBox(height:5),
    const Text('Scheduled automatic generation will activate after backend setup. For now, create each pending bill manually from this list.',
      style:TextStyle(color:_muted,fontSize:12)),
    const SizedBox(height:12),
    if(widget.tenants.where((t)=>t['billMonth']!='${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2,'0')}').isEmpty)empty('All active tenants have a bill for this month.'),
    ...widget.tenants.where((t)=>t['billMonth']!='${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2,'0')}').map(_billTenantTile),
  ] else ...[
    const Text('MANUAL BILL CREATION',
      style:TextStyle(color:_muted,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2)),
    const SizedBox(height:10),
    TextField(controller:_tenantSearch,
      onChanged:(_)=>setState((){}),
      decoration:InputDecoration(
        hintText:'Search tenant, flat or room',
        prefixIcon:const Icon(Icons.search,color:_o),
        filled:true,fillColor:Colors.white,
        border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),
          borderSide:const BorderSide(color:_line)))),
    const SizedBox(height:12),
    ...widget.tenants.where((t){
      final q=_tenantSearch.text.trim().toLowerCase();
      return q.isEmpty || ('${t['name']??''} ${t['unit']??''}').toLowerCase().contains(q);
    }).map(_billTenantTile),
    if(widget.tenants.isEmpty)empty('Add a tenant before creating a manual bill.'),
  ],
 ]);
 Widget _billTabButton(String label,int value)=>InkWell(
  onTap:()=>setState(()=>_billTab=value),
  borderRadius:BorderRadius.circular(11),
  child:Container(padding:const EdgeInsets.symmetric(vertical:12,horizontal:5),
   decoration:BoxDecoration(
    color:_billTab==value?Colors.white:Colors.transparent,
    borderRadius:BorderRadius.circular(11),
    boxShadow:_billTab==value?[const BoxShadow(color:Color(0x12000000),blurRadius:6)]:[]),
   child:Text(label,textAlign:TextAlign.center,
    style:TextStyle(fontSize:11,fontWeight:FontWeight.w800,
      color:_billTab==value?_o:_muted))));
 Widget _billTenantTile(Map<String,String> t)=>Card(
  color:Colors.white,elevation:0,
  shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(14),
    side:const BorderSide(color:_line)),
  child:ListTile(
   leading:const CircleAvatar(backgroundColor:Color(0xFFFFF0E5),
    child:Icon(Icons.person_outline,color:_o)),
   title:Text(t['name']??'Tenant',
    style:const TextStyle(fontWeight:FontWeight.w800,color:_ink)),
   subtitle:Text('Unit ${t['unit']??'-'} • Monthly rent ₹${t['rent']??'0'}'),
   trailing:TextButton(onPressed:()=>createBill(t),
    child:const Text('Create bill')),
  ));
 Future<void> pickTenant()async{if(widget.tenants.isEmpty)return;final t=await showDialog<Map<String,String>>(context:context,builder:(x)=>SimpleDialog(title:const Text('Select tenant'),children:widget.tenants.map((e)=>SimpleDialogOption(onPressed:()=>Navigator.pop(x,e),child:Text((e['name']??'')+' • '+(e['unit']??'')))).toList()));if(t!=null)createBill(t);}
 Future<void> createBill(Map<String,String> t)async{
  final now=DateTime.now();
  final period='${now.year}-${now.month.toString().padLeft(2,'0')}';
  if(t['billMonth']==period){
    if(mounted)showDialog(context:context,builder:(x)=>AlertDialog(
      title:const Text('Bill already created'),
      content:const Text('A bill for this tenant already exists for the current month.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(x),child:const Text('OK'))]));
    return;
  }
  final cur=await ask('Current meter reading','Enter current reading',number:true);
  if(cur==null)return;
  final current=int.tryParse(cur), previous=int.tryParse(t['meter']??'0');
  if(current==null||current<0||previous==null||current<previous){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content:Text('Enter a valid meter reading equal to or higher than the previous reading.')));
    return;
  }
  final rate=int.tryParse(t['rate']??'8')??8;
  final rent=int.tryParse(t['rent']??'0')??0;
  if(rate<0||rent<0){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content:Text('Rent and electricity rate cannot be negative.')));
    return;
  }
  final units=current-previous;
  final elec=units*rate;
  final total=rent+elec;
  final adv=int.tryParse(t['advance']??'0')??0;
  final used=adv.clamp(0,total);
  final payable=total-used;
  final stamp=now.toIso8601String();
  t['meter']=cur;
  t['advance']=(adv-used).toString();
  t['due']=payable.toString();
  t['billMonth']=period;
  widget.payments.insert(0,{
    'name':t['name']??'','unit':t['unit']??'','uid':t['uid']??'',
    'amount':payable.toString(),
    'status':payable==0?'Paid – advance adjusted':'Created – demo',
    'date':stamp.substring(0,10),'billMonth':period,
    'detail':'Rent ₹$rent + electricity $units × ₹$rate. Advance used ₹$used; remaining advance ₹${adv-used}.',
  });
  setState((){});widget.changed();
  if(mounted)showDialog(context:context,builder:(x)=>AlertDialog(
    title:const Text('Bill created – demo'),
    content:Text('Total ₹$total\nAdvance used ₹$used\nPayable ₹$payable'
      +(payable==0?'\nFully covered by advance.':'\nWhatsApp sending is not connected.')),
    actions:[TextButton(onPressed:()=>Navigator.pop(x),child:const Text('Done'))]));
 }
 Widget income()=>_IncomeHistory(payments:widget.payments);
 int received()=>widget.payments.where((p)=>p['status']=='Approved').fold(0,(s,p)=>s+(int.tryParse(p['amount']??'0')??0));
 Widget metric(String s)=>Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(12),border:Border.all(color:_line)),child:Row(children:[Expanded(child:Text(s)),Text('₹'+received().toString(),style:const TextStyle(fontWeight:FontWeight.w800))]));
 Future<void> addProperty()async{
  final n=await ask('Property name','e.g. Geeta Maa Residency');
  if(n==null||n.trim().isEmpty)return;
  final city=await ask('City','City name');
  if(city==null||city.trim().isEmpty)return;
  final address=await ask('Full address','House / street / area');
  if(address==null||address.trim().isEmpty)return;
  final rent=await ask('Default monthly rent (₹)','Enter amount',number:true);
  if(rent==null||rent.trim().isEmpty)return;
  final rentValue=int.tryParse(rent.trim());
  if(rentValue==null||rentValue<0){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content:Text('Enter a valid non-negative rent amount.')));
    return;
  }
  final initials=n.trim().split(RegExp(r'\\s+')).where((x)=>x.isNotEmpty)
    .take(2).map((x)=>x[0].toUpperCase()).join();
  final code='$initials-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
  widget.properties.insert(0,{
    'name':n.trim(),'city':city.trim(),'address':address.trim(),
    'rent':rentValue.toString(),'code':code,
    'detail':'$address, $city • Default rent ₹$rentValue • Property code: $code',
  });
  setState((){});widget.changed();
  if(mounted)ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content:Text('Property added. Join code: $code')));
}
 Future<void> announcement()async{final message=TextEditingController();String? attachment;final ok=await showDialog<bool>(context:context,builder:(x)=>StatefulBuilder(builder:(x,refresh)=>AlertDialog(title:const Text('Create announcement'),content:SizedBox(width:420,child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:message,maxLines:4,decoration:const InputDecoration(hintText:'Write a message for tenants',border:OutlineInputBorder())),const SizedBox(height:12),OutlinedButton.icon(onPressed:()async{final result=await FilePicker.platform.pickFiles();if(result!=null){refresh(()=>attachment=result.files.single.name);}},icon:const Icon(Icons.attach_file),label:Text(attachment??'Attach photo or document')),if(attachment!=null)Text('Attached: $attachment',style:const TextStyle(fontSize:12,color:_muted))])),actions:[TextButton(onPressed:()=>Navigator.pop(x,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(x,true),child:const Text('Save'))])));if(ok==true&&message.text.trim().isNotEmpty){widget.announcements.insert(0,{'title':'Announcement','detail':message.text.trim(),'attachment':attachment??'No attachment','status':'Saved – WhatsApp not connected'});setState((){});widget.changed();}message.dispose();}
 Future<void> advance()async{if(widget.tenants.isEmpty){showDialog(context:context,builder:(x)=>AlertDialog(title:const Text('No tenants available'),content:const Text('Advance payment add karne se pehle New Tenant se tenant add karein.'),actions:[TextButton(onPressed:()=>Navigator.pop(x),child:const Text('OK'))]));return;}final t=await showDialog<Map<String,String>>(context:context,builder:(x)=>SimpleDialog(title:const Text('Select tenant'),children:widget.tenants.map((e)=>SimpleDialogOption(onPressed:()=>Navigator.pop(x,e),child:Text((e['name']??'')+' • Flat '+(e['unit']??'')))).toList()));if(t==null)return;final a=await ask('Advance amount','Amount in ₹',number:true);if(a==null||int.tryParse(a)==null)return;t['advance']=((int.tryParse(t['advance']??'0')??0)+int.parse(a)).toString();widget.advances.insert(0,{'name':t['name']??'','unit':t['unit']??'','amount':a,'status':'Advance receipt – demo'});setState((){});widget.changed();}
 Widget empty(String s)=>Container(padding:const EdgeInsets.all(24),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:_line)),child:Text(s,textAlign:TextAlign.center,style:const TextStyle(color:_muted)));
}

class _IncomeHistory extends StatefulWidget{
 final List<Map<String,String>> payments;
 const _IncomeHistory({required this.payments});
 @override State<_IncomeHistory> createState()=>_IncomeHistoryState();
}
class _IncomeHistoryState extends State<_IncomeHistory>{
 int year=DateTime.now().year;
 static const months=['January','February','March','April','May','June','July','August','September','October','November','December'];
 List<Map<String,String>> monthPayments(int m)=>widget.payments.where((p)=>p['date']!=null&&p['date']!.startsWith('$year-${m.toString().padLeft(2,'0')}')&&p['status']=='Approved').toList();
 @override Widget build(BuildContext context)=>ListView(padding:const EdgeInsets.all(16),children:[
 const Text('Income dashboard',style:TextStyle(fontSize:23,fontWeight:FontWeight.w800,color:_ink)),
 Container(margin:const EdgeInsets.symmetric(vertical:14),padding:const EdgeInsets.symmetric(horizontal:14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:_line)),child:Row(children:[const Icon(Icons.calendar_month,color:_o),const SizedBox(width:10),const Expanded(child:Text('Select year',style:TextStyle(fontWeight:FontWeight.w700))),DropdownButton<int>(value:year,underline:const SizedBox(),items:List.generate(8,(i)=>DateTime.now().year-i).map((y)=>DropdownMenuItem(value:y,child:Text(y.toString()))).toList(),onChanged:(v)=>setState(()=>year=v!))])),
 _metric('Selected year received',widget.payments.where((p)=>p['date']?.startsWith('$year-')==true&&p['status']=='Approved').fold(0,(s,p)=>s+(int.tryParse(p['amount']??'0')??0))),
 const Text('Monthly history',style:TextStyle(fontSize:18,fontWeight:FontWeight.w800)),
  ...List.generate(12, (i) {
    final ps = monthPayments(i + 1);
    final total = ps.fold(0, (sum, p) => sum + (int.tryParse(p['amount'] ?? '0') ?? 0));
    return Card(
      color: Colors.white,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFFFE5D2),
          child: Text('${i + 1}', style: const TextStyle(color: _o, fontWeight: FontWeight.w800)),
        ),
        title: Text(months[i], style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${ps.length} approved payments'),
        trailing: Text('₹$total', style: const TextStyle(color: _o, fontWeight: FontWeight.w800)),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => _MonthPayments(title: '${months[i]} $year', payments: ps),
          ),
        ),
      ),
    );
  }),
 ]);
 Widget _metric(String label,int amount)=>Container(margin:const EdgeInsets.only(bottom:8),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(12),border:Border.all(color:_line)),child:Row(children:[Expanded(child:Text(label)),Text('₹$amount',style:const TextStyle(fontWeight:FontWeight.w800,color:_o))]));
}
class _MonthPayments extends StatelessWidget{
 final String title; final List<Map<String,String>> payments;
 const _MonthPayments({required this.title,required this.payments});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _bg,
    appBar: AppBar(title: Text(title), backgroundColor: _bg),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (payments.isEmpty) const Text('No approved payments recorded for this month.'),
        ...payments.map((p) => Card(
          color: Colors.white,
          child: ListTile(
            title: Text(p['name'] ?? 'Tenant'),
            subtitle: Text('Flat ${p['unit'] ?? '-'} • ${p['date'] ?? ''}'),
            trailing: Text('₹${p['amount'] ?? '0'}', style: const TextStyle(color: _o, fontWeight: FontWeight.w800)),
          ),
        )),
      ],
    ),
  );
}

class _NookFeatureSearch extends SearchDelegate<String?> {
 final ValueChanged<String> onOpen;
 _NookFeatureSearch(this.onOpen);
 static const features=<String>[
 'Recent Payments','Monthly Rent','Pending Rent','Make Bill','New Tenant','Complaints','Tenant List','Advance Payment','Announcement','Add Property',
 'Security Deposit Management','Maintenance Management','Reports & Analytics','Tenant Exit Management','Meter History','Multiple Owner/Manager Access','Automatic Rent Reminders','Inventory Register','Help & Support Centre','Notification Centre','Digital Receipts','Activity Log','Account Security','Document Vault','Language Settings','Tenant History','Calendar & Events','Vacancy & Room Availability','Rental Agreement Management','Property Inspection','Expense & Profit Tracking','Tenant Self-Service Portal','Property Listing & Leads','Lead Management CRM','Smart Insights','Partial Payments & Payment Plans','Late Fee & Grace Period Rules','Bank Reconciliation','Owner Statements','Tenant Application & Screening','Digital Agreement Signing','Visitor & Delivery Management','Parking & Key Register','Staff Attendance & Shift Roster','Vendor Contracts','Purchase Requests','Amenity Booking','Polls & Resident Feedback','Accounting Export'
 ];
 @override List<Widget> buildActions(BuildContext context)=>[if(query.isNotEmpty)IconButton(onPressed:()=>query='',icon:const Icon(Icons.close_rounded))];
 @override Widget buildLeading(BuildContext context)=>IconButton(onPressed:()=>close(context,null),icon:const Icon(Icons.arrow_back_rounded));
 @override Widget buildResults(BuildContext context)=>_results(context);
 @override Widget buildSuggestions(BuildContext context)=>_results(context);
 Widget _results(BuildContext context){final q=query.trim().toLowerCase();final matches=features.where((s)=>q.isEmpty||s.toLowerCase().contains(q)).toList();return ListView(padding:const EdgeInsets.fromLTRB(16,8,16,24),children:[
 if(q.isEmpty)const Padding(padding:EdgeInsets.only(bottom:12),child:Text('Find a feature and jump straight to it.',style:TextStyle(color:_muted))),
 if(matches.isEmpty)const Padding(padding:EdgeInsets.all(24),child:Text('No matching feature found. Try another keyword.',textAlign:TextAlign.center,style:TextStyle(color:_muted))),
 ...matches.map((s)=>ListTile(leading:const CircleAvatar(backgroundColor:Color(0xFFFFF0E5),child:Icon(Icons.bolt_rounded,color:_o)),title:Text(s,style:const TextStyle(color:_ink,fontWeight:FontWeight.w700)),trailing:const Icon(Icons.arrow_forward_ios_rounded,size:15,color:_muted),onTap:(){close(context,s);onOpen(s);}))
 ]);}
}
