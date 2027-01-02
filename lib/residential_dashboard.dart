import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'nook_subscription_screen.dart';
import 'nook_intelligence_screen.dart';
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
  try{await _syncFromCloud();}catch(_){/* Use cached data when the network is unavailable. */}
  if(mounted)setState(()=>_loading=false);
 }
  Future<void> _syncFromCloud() async {
  final client=Supabase.instance.client;
  final user=client.auth.currentUser;
  if(user==null)return;
  final rows=await client.from('properties')
    .select('id,name,mode,category,address,status,created_at')
    .eq('owner_id',user.id).order('created_at',ascending:false);
  properties.clear();
  final propertyNames=<String,String>{};
  final ids=<String>[];
  for(final raw in rows as List){
    final p=Map<String,dynamic>.from(raw as Map);
    final a=Map<String,dynamic>.from(p['address'] as Map? ?? {});
    final id=p['id'].toString();
    ids.add(id);
    propertyNames[id]=p['name']?.toString()??'Property';
    properties.add({
      'id':id,'name':p['name']?.toString()??'Property',
      'city':a['city']?.toString()??'','address':a['line1']?.toString()??'',
      'status':p['status']?.toString()??'draft','mode':p['mode']?.toString()??'normal_rental',
      'rent':'0','detail':(a['line1']?.toString()??'')+', '+(a['city']?.toString()??''),
    });
  }
  tenants.clear();requests.clear();payments.clear();complaints.clear();
  if(ids.isEmpty)return;
  final memberRows=await client.from('memberships')
    .select('id,property_id,unit_id,user_id,status,rent_amount,security_deposit,start_date,bed_id,profiles(display_name,email,phone),units(label)')
    .inFilter('property_id',ids).eq('status','active').order('created_at',ascending:false);
  final members=(memberRows as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
  final memberIds=members.map((m)=>m['id'].toString()).toList();
  final billRows=memberIds.isEmpty?[]:await client.from('bills')
    .select('id,membership_id,period_start,total_amount,status,created_at')
    .inFilter('membership_id',memberIds).order('created_at',ascending:false);
  final bills=(billRows as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
  final meterRows=memberIds.isEmpty?[]:await client.from('meter_readings')
    .select('membership_id,reading_value,reading_at').inFilter('membership_id',memberIds)
    .order('reading_at',ascending:false);
  final latestMeter=<String,String>{};
  for(final raw in meterRows as List){
    final m=Map<String,dynamic>.from(raw as Map);
    latestMeter.putIfAbsent(m['membership_id'].toString(),()=>m['reading_value'].toString());
  }
  for(final m in members){
    final profile=Map<String,dynamic>.from(m['profiles'] as Map? ?? {});
    final unit=Map<String,dynamic>.from(m['units'] as Map? ?? {});
    final id=m['id'].toString();
    final personalBills=bills.where((b)=>b['membership_id'].toString()==id).toList();
    final due=personalBills.where((b)=>['issued','partially_paid','overdue'].contains(b['status']))
      .fold<double>(0,(sum,b)=>sum+(b['total_amount'] as num).toDouble());
    tenants.add({
      'id':id,'userId':m['user_id'].toString(),'startDate':m['start_date']?.toString()??'',
      'name':profile['display_name']?.toString()??'Tenant',
      'email':profile['email']?.toString()??'','phone':profile['phone']?.toString()??'',
      'propertyId':m['property_id'].toString(),
      'property':propertyNames[m['property_id'].toString()]??'Property',
      'unit':unit['label']?.toString()??'Not assigned',
      'rent':(m['rent_amount'] as num).toStringAsFixed(0),
      'due':due.toStringAsFixed(0),'rentStatus':due>0?'Pending':'Paid',
      'uid':id,'meter':latestMeter[id]??'0','rate':'0','advance':'0',
      'billMonth':personalBills.isEmpty?'':personalBills.first['period_start'].toString().substring(0,7),
      'deposit':(m['security_deposit'] as num).toStringAsFixed(0),
    });
  }
  final memberById=<String,Map<String,dynamic>>{for(final m in members)m['id'].toString():m};
  final billById=<String,Map<String,dynamic>>{for(final b in bills)b['id'].toString():b};
  final payRows=await client.from('payment_submissions')
    .select('id,bill_id,tenant_id,amount,status,created_at,reference')
    .order('created_at',ascending:false).limit(100);
  for(final raw in payRows as List){
    final p=Map<String,dynamic>.from(raw as Map);
    final bill=billById[p['bill_id'].toString()];
    final member=bill==null?null:memberById[bill['membership_id'].toString()];
    if(member==null)continue;
    final profile=Map<String,dynamic>.from(member['profiles'] as Map? ?? {});
    final unit=Map<String,dynamic>.from(member['units'] as Map? ?? {});
    payments.add({
      'id':p['id'].toString(),'name':profile['display_name']?.toString()??'Tenant',
      'unit':unit['label']?.toString()??'','amount':(p['amount'] as num).toStringAsFixed(0),
      'status':p['status'].toString(),'date':p['created_at'].toString().substring(0,10),
      'detail':p['reference']?.toString()??'Payment submitted',
    });
  }
  final maintenance=await client.from('maintenance_requests')
    .select('id,property_id,title,description,status,priority,created_at')
    .inFilter('property_id',ids).order('created_at',ascending:false);
  for(final raw in maintenance as List){
    final x=Map<String,dynamic>.from(raw as Map);
    complaints.add({
      'id':x['id'].toString(),'title':x['title'].toString(),
      'detail':x['description'].toString(),'status':x['status'].toString(),
      'priority':x['priority'].toString(),
      'property':propertyNames[x['property_id'].toString()]??'Property',
    });
  }
  for(final id in ids){
    try{
      final response=await client.functions.invoke('nook-property-access',
        body:{'action':'list_join_requests','property_id':id});
      if(response.status<200||response.status>=300||response.data is! Map)continue;
      final data=Map<String,dynamic>.from(response.data as Map);
      for(final raw in (data['requests'] as List? ?? [])){
        final r=Map<String,dynamic>.from(raw as Map);
        final p=Map<String,dynamic>.from(r['tenant'] as Map? ?? {});
        requests.add({
          'id':r['id'].toString(),'name':p['display_name']?.toString()??'Tenant',
          'phone':p['phone']?.toString()??'','email':p['email']?.toString()??'',
          'propertyId':id,'property':propertyNames[id]??'Property',
          'status':r['status']=='pending'?'Pending approval':r['status'].toString(),
        });
      }
    }catch(_){/* Other property data remains available when a request list is unavailable. */}
  }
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
 void open(String title) {
  final Widget page = title == 'New Tenant'
    ? _ResidentialJoinRequestsPage(properties: properties)
    : _FeaturePage(title:title,properties:properties,tenants:tenants,requests:requests,complaints:complaints,payments:payments,advances:advances,announcements:announcements,changed:_changed);
  Navigator.push(context,MaterialPageRoute(builder:(_)=>page));
 }
 @override Widget build(BuildContext context)=>Scaffold(backgroundColor:_bg,body:_loading?const Center(child:CircularProgressIndicator(color:_o)):SafeArea(child:switch(tab){0=>home(),1=>propertiesPage(),2=>financePage(),3=>operationsPage(),_=>profile()}),bottomNavigationBar:NavigationBar(backgroundColor:Colors.white,indicatorColor:const Color(0xFFFFE5D2),labelTextStyle:WidgetStateProperty.resolveWith((states)=>TextStyle(color:states.contains(WidgetState.selected)?_o:_muted,fontWeight:FontWeight.w700,fontSize:10)),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),destinations:const [NavigationDestination(icon:Icon(Icons.grid_view_rounded),label:'Home'),NavigationDestination(icon:Icon(Icons.apartment_rounded),label:'Properties'),NavigationDestination(icon:Icon(Icons.payments_outlined),label:'Finance'),NavigationDestination(icon:Icon(Icons.tune_rounded),label:'Operations'),NavigationDestination(icon:Icon(Icons.person_outline),label:'Profile')]));
 Widget _sectionHeader(String title,String subtitle)=>Padding(padding:const EdgeInsets.only(bottom:16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:_ink,fontSize:25,fontWeight:FontWeight.w900,letterSpacing:-.6)),const SizedBox(height:5),Text(subtitle,style:const TextStyle(color:_muted,fontSize:12))]));
 Widget _moduleTile(String title,String subtitle,IconData icon,VoidCallback action)=>Container(margin:const EdgeInsets.only(bottom:10),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:_line)),child:ListTile(contentPadding:const EdgeInsets.symmetric(horizontal:14,vertical:5),leading:Container(width:42,height:42,decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(13)),child:Icon(icon,color:_o)),title:Text(title,style:const TextStyle(color:_ink,fontWeight:FontWeight.w800,fontSize:13)),subtitle:Text(subtitle,style:const TextStyle(color:_muted,fontSize:11)),trailing:const Icon(Icons.arrow_forward_ios_rounded,size:15,color:_muted),onTap:action));
 Widget propertiesPage()=>ListView(padding:const EdgeInsets.fromLTRB(18,18,18,28),children:[_sectionHeader('Properties','Manage every rental space from one place.'),Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:const Color(0xFFFFEBDD),borderRadius:BorderRadius.circular(18)),child:Row(children:[const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Your portfolio',style:TextStyle(color:_ink,fontWeight:FontWeight.w800,fontSize:16)),SizedBox(height:4),Text('Add properties, organise units and track occupancy.',style:TextStyle(color:_muted,fontSize:11))])),FilledButton.icon(onPressed:()=>open('Add Property'),style:FilledButton.styleFrom(backgroundColor:_o),icon:const Icon(Icons.add,size:17),label:const Text('Add'))])),const SizedBox(height:16),_moduleTile('All properties','${properties.length} properties in your portfolio',Icons.apartment,()=>open('Add Property')),_moduleTile('Units & availability','Rooms, flats, beds and vacant spaces',Icons.meeting_room,()=>open('Property Units')),_moduleTile('Tenant directory','${tenants.length} active tenant records',Icons.groups_rounded,()=>open('Tenant List')),_moduleTile('Joining requests','Review and approve tenant requests',Icons.person_add_alt_1,()=>open('New Tenant'))]);
 Widget financePage()=>ListView(padding:const EdgeInsets.fromLTRB(18,18,18,28),children:[_sectionHeader('Finance','Bills, rent collection and payment records.'),_moduleTile('Make Bill','Create monthly rent + electricity bills',Icons.receipt_long,()=>open('Make Bill')),_moduleTile('Pending Rent','Track outstanding tenant dues',Icons.pending_actions,()=>open('Pending Rent')),_moduleTile('Recent Payments','Review tenant payment submissions',Icons.payments_outlined,()=>open('Recent Payments')),_moduleTile('Monthly Rent','View month-wise income history',Icons.calendar_month,()=>open('Monthly Rent')),_moduleTile('Advance Payments','Record and adjust tenant advances',Icons.account_balance_wallet,()=>open('Advance Payment'))]);
 Widget operationsPage()=>ListView(padding:const EdgeInsets.fromLTRB(18,18,18,28),children:[_sectionHeader('Operations','Daily tenant communication and property operations.'),_moduleTile('Tenant management','Tenant details, units and status',Icons.people_alt,()=>open('Tenant List')),_moduleTile('Complaints & maintenance','Review and track reported issues',Icons.handyman,()=>open('Complaints')),_moduleTile('Announcements','Prepare updates for your tenants',Icons.campaign,()=>open('Announcement')),_moduleTile('Notifications','Activity and important reminders',Icons.notifications_active,()=>open('Notifications')),_moduleTile('Documents & agreements','Keep rental documents organised',Icons.folder_copy,()=>open('Documents')),_moduleTile('NOOK ecosystem','Discover, Services, Intelligence and Admin workspaces',Icons.apps_rounded,()=>Navigator.push(context,MaterialPageRoute(builder:(_)=>const NookPlatformModules()))) ]);
 Widget home()=>ListView(padding:const EdgeInsets.fromLTRB(18,12,18,30),children:[
 Row(children:[const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:154,height:42,child:CustomPaint(painter:NookWordmarkPainter())),Text('Every space. One place.',style:TextStyle(color:_muted,fontSize:10,fontWeight:FontWeight.w500))])),IconButton(onPressed:()=>open('Notifications'),icon:const Icon(Icons.notifications_none_rounded,color:_ink,size:25)),InkWell(onTap:()=>setState(()=>tab=4),borderRadius:BorderRadius.circular(30),child:const CircleAvatar(radius:21,backgroundColor:Color(0xFFFFE5D2),child:Icon(Icons.person_rounded,color:_ink,size:23)))]),
 const SizedBox(height:18),_paymentHero(),
 const SizedBox(height:25),Row(children:[const Expanded(child:Text('Quick Actions',style:TextStyle(color:_ink,fontSize:21,fontWeight:FontWeight.w900,letterSpacing:-.5))),TextButton(onPressed:()=>setState(()=>tab=3),child:const Text('See all',style:TextStyle(color:_o,fontWeight:FontWeight.w700)))]),
 const SizedBox(height:8),Row(children:[Expanded(child:_quickAction('Add Tenant',Icons.person_add_alt_1,Color(0xFFFFE7D8),()=>open('New Tenant'))),const SizedBox(width:10),Expanded(child:_quickAction('Add Unit',Icons.add_home_work_rounded,Color(0xFFFFF0DF),()=>open('Property Units'))),const SizedBox(width:10),Expanded(child:_quickAction('Payment',Icons.account_balance_wallet_rounded,Color(0xFFFFE7D8),()=>open('Recent Payments'))),const SizedBox(width:10),Expanded(child:_quickAction('Add Lease',Icons.edit_document,Color(0xFFF2EEE9),()=>open('Documents')))]),
 const SizedBox(height:27),Row(children:[const Expanded(child:Text('Overview',style:TextStyle(color:_ink,fontSize:22,fontWeight:FontWeight.w900,letterSpacing:-.5))),Container(padding:const EdgeInsets.symmetric(horizontal:12,vertical:8),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(22),border:Border.all(color:_line)),child:const Text('This Month',style:TextStyle(color:_muted,fontSize:11,fontWeight:FontWeight.w700)))]),
 const SizedBox(height:13),GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:12,mainAxisSpacing:12,childAspectRatio:1.13,children:[
 _overviewCard('Total Properties',properties.length.toString(),'Managed properties',Icons.apartment_rounded,Color(0xFFFFE7D8),_o,()=>setState(()=>tab=1)),
 _overviewCard('Active Tenants',tenants.length.toString(),'Tenant records',Icons.groups_rounded,Color(0xFFE8F4E8),Color(0xFF24834A),()=>open('Tenant List')),
 _overviewCard('Pending Requests',requests.where((e)=>e['status']=='Pending approval').length.toString(),'Awaiting approval',Icons.assignment_outlined,Color(0xFFFFE7E7),Color(0xFFD94A4A),()=>open('New Tenant')),
 _overviewCard('Rent Pending',_pendingRentCount().toString(),'Unpaid rent records',Icons.currency_rupee_rounded,Color(0xFFFFE7D8),_o,()=>open('Pending Rent'))]),
 const SizedBox(height:23),Container(padding:const EdgeInsets.all(17),decoration:BoxDecoration(color:const Color(0xFFFFE4CF),borderRadius:BorderRadius.circular(20)),child:Row(children:[Container(width:43,height:43,decoration:BoxDecoration(color:Colors.white.withValues(alpha:.65),borderRadius:BorderRadius.circular(14)),child:const Icon(Icons.auto_awesome_rounded,color:_o)),const SizedBox(width:12),const Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Your property workspace',style:TextStyle(color:_ink,fontSize:14,fontWeight:FontWeight.w800)),SizedBox(height:3),Text('Manage tenants, bills and daily operations in one place.',style:TextStyle(color:_muted,fontSize:10))])),const Icon(Icons.arrow_forward_ios_rounded,color:_ink,size:15)])),
 const SizedBox(height:22),const Text('More from your workspace',style:TextStyle(color:_ink,fontSize:18,fontWeight:FontWeight.w800)),const SizedBox(height:11),
 GridView.count(crossAxisCount:2,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisSpacing:10,mainAxisSpacing:10,childAspectRatio:3.1,children:[compact('Complaints',Icons.support_agent,complaints.length,()=>open('Complaints')),compact('Advance Payment',Icons.account_balance_wallet,null,()=>open('Advance Payment')),compact('Announcements',Icons.campaign,null,()=>open('Announcement')),compact('Add Property',Icons.add_home_work,null,()=>open('Add Property'))])
 ]);
 Widget _paymentHero()=>Container(height:190,clipBehavior:Clip.antiAlias,decoration:BoxDecoration(borderRadius:BorderRadius.circular(25),gradient:const LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Color(0xFFFF8A3D),Color(0xFFF07832),Color(0xFFE96A25)]),boxShadow:const [BoxShadow(color:Color(0x24F07832),blurRadius:18,offset:Offset(0,8))]),child:Stack(children:[Positioned(right:-36,top:-56,child:Container(width:190,height:190,decoration:BoxDecoration(color:Colors.white.withValues(alpha:.12),shape:BoxShape.circle))),Positioned(right:-18,bottom:-3,width:210,height:150,child:Image.asset('assets/nook_owner_hero_3d.jpg',fit:BoxFit.contain,alignment:Alignment.bottomRight,errorBuilder:(_,__,___)=>const SizedBox.shrink())),Padding(padding:const EdgeInsets.fromLTRB(20,20,14,18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:7),decoration:BoxDecoration(color:Colors.white.withValues(alpha:.18),borderRadius:BorderRadius.circular(22)),child:const Row(mainAxisSize:MainAxisSize.min,children:[Icon(Icons.account_balance_wallet_outlined,color:Colors.white,size:17),SizedBox(width:7),Text('Total Payments',style:TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w700))])),const Spacer(),Text('₹${_totalPayments()}',style:const TextStyle(color:Colors.white,fontSize:34,fontWeight:FontWeight.w900,letterSpacing:-1.1)),const SizedBox(height:3),const Text('Recorded payments',style:TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w500)),const SizedBox(height:9),const Row(children:[Icon(Icons.calendar_month_rounded,color:Colors.white,size:16),SizedBox(width:6),Text('This month',style:TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w700))])]))]));
 Widget _quickAction(String title,IconData icon,Color tint,VoidCallback action)=>InkWell(onTap:action,borderRadius:BorderRadius.circular(18),child:Column(children:[Container(height:66,width:double.infinity,decoration:BoxDecoration(color:tint,borderRadius:BorderRadius.circular(18)),child:Icon(icon,color:title=='Add Lease'?_ink:_o,size:27)),const SizedBox(height:8),Text(title,textAlign:TextAlign.center,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:_ink,fontSize:10,fontWeight:FontWeight.w700))]));
 Widget _overviewCard(String title,String value,String subtitle,IconData icon,Color tint,Color iconColor,VoidCallback action)=>Material(color:Colors.white,borderRadius:BorderRadius.circular(19),child:InkWell(onTap:action,borderRadius:BorderRadius.circular(19),child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(borderRadius:BorderRadius.circular(19),border:Border.all(color:const Color(0xFFF3E8DE)),boxShadow:const [BoxShadow(color:Color(0x0A292521),blurRadius:12,offset:Offset(0,4))]),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(children:[Expanded(child:Text(title,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:_muted,fontSize:11,fontWeight:FontWeight.w700))),Container(width:35,height:35,decoration:BoxDecoration(color:tint,borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:iconColor,size:19))]),const Spacer(),Text(value,style:const TextStyle(color:_ink,fontSize:27,fontWeight:FontWeight.w900,letterSpacing:-.7)),const SizedBox(height:3),Text(subtitle,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:_muted,fontSize:9))]))));
 String _totalPayments(){final total=payments.fold<double>(0,(sum,p)=>sum+(double.tryParse((p['amount']??p['total']??'0').replaceAll(',','').replaceAll('₹','').trim())??0));return total.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'),(m)=>'\${m[1]},');}
 int _pendingRentCount()=>tenants.where((t)=>t['rentStatus']=='Pending'||t['paymentStatus']=='Pending').length;
 Widget compact(String s,IconData i,int? n,VoidCallback f)=>Material(color:Colors.white,borderRadius:BorderRadius.circular(14),child:InkWell(onTap:f,borderRadius:BorderRadius.circular(14),child:Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:9),decoration:BoxDecoration(borderRadius:BorderRadius.circular(14),border:Border.all(color:_line)),child:Row(children:[Icon(i,color:_o,size:17),const SizedBox(width:7),Expanded(child:Text(s,maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:_ink))),if(n!=null)Container(padding:const EdgeInsets.symmetric(horizontal:6,vertical:3),decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(8)),child:Text(n.toString(),style:const TextStyle(fontSize:10,fontWeight:FontWeight.w900,color:_o))) ]))));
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
 Widget content(){if(widget.title=='Make Bill')return _ResidentialBillingScreen(tenants:widget.tenants);if(widget.title=='Payment Verification')return _ResidentialPaymentReviewScreen(tenants:widget.tenants);if(widget.title=='Subscription')return NookSubscriptionScreen(properties:widget.properties,workspaceType:'residential');if(widget.title=='NOOK Intelligence')return const NookIntelligenceScreen(workspaceType:'normal_rental');if(widget.title=='Monthly Rent')return income();if(widget.title=='Add Property')return propertyListings();final rows=records();return ListView(padding:const EdgeInsets.all(16),children:[if(widget.title=='Announcement')const Text('Send an update to all tenants. WhatsApp delivery is not connected.',style:TextStyle(color:_muted)),if(rows.isEmpty)empty('No '+widget.title.toLowerCase()+' yet'),...rows.map(record)]);}
 Widget propertyListings()=>ListView(padding:const EdgeInsets.all(16),children:[
  const Text('Manage your property records and prepare rental listings for the NOOK marketplace.',
    style:TextStyle(color:_muted,fontSize:12)),
  const SizedBox(height:12),
  if(widget.properties.isEmpty)empty('No properties added yet'),
  ...widget.properties.map((p)=>Container(
    margin:const EdgeInsets.only(bottom:12),padding:const EdgeInsets.all(15),
    decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16),border:Border.all(color:_line)),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(p['name']??'Property',style:const TextStyle(color:_ink,fontWeight:FontWeight.w900,fontSize:16)),
      const SizedBox(height:4),
      Text(p['detail']??p['address']??'',style:const TextStyle(color:_muted,fontSize:11)),
      const SizedBox(height:8),
      Text(p['status']??'Saved',style:const TextStyle(color:_o,fontSize:11,fontWeight:FontWeight.w800)),
      const SizedBox(height:10),
      if((p['id']??'').isNotEmpty)
        SizedBox(width:double.infinity,child:OutlinedButton.icon(
          onPressed:()=>Navigator.push(context,MaterialPageRoute(
            builder:(_)=>_OwnerListingEditorScreen(property:p))),
          icon:const Icon(Icons.publish_outlined),label:const Text('Prepare / submit marketplace listing'))),
    ]),
  )),
 ]);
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
 Future<void> addProperty() async {
  final name = await ask('Property name','e.g. Geeta Maa Residency');
  if (name == null || name.trim().isEmpty) return;
  final city = await ask('City','City name');
  if (city == null || city.trim().isEmpty) return;
  final address = await ask('Full address','House / street / area');
  if (address == null || address.trim().isEmpty) return;
  final rent = await ask('Default monthly rent (₹)','Enter amount',number:true);
  if (rent == null || rent.trim().isEmpty) return;
  final rentValue = double.tryParse(rent.trim());
  if (rentValue == null || rentValue < 0) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content:Text('Enter a valid non-negative rent amount.')));
    return;
  }

  try {
    final response = await Supabase.instance.client.functions.invoke(
      'nook-property-access',
      body: {
        'action': 'create_property',
        'name': name.trim(),
        'city': city.trim(),
        'address': address.trim(),
        'category': 'Flat',
        'mode': 'normal_rental',
        'monthly_fee': rentValue,
      },
    );
    if (response.status < 200 || response.status >= 300 || response.data is! Map) {
      throw Exception('Property could not be saved to NOOK.');
    }
    final payload = Map<String, dynamic>.from(response.data as Map);
    final property = Map<String, dynamic>.from(payload['property'] as Map);
    final code = payload['building_code']?.toString() ?? '';
    widget.properties.insert(0, {
      'id': property['id']?.toString() ?? '',
      'name': name.trim(),
      'city': city.trim(),
      'address': address.trim(),
      'rent': rentValue.toString(),
      'detail': '$address, $city • Default rent ₹$rentValue',
      'status': 'Draft – not published',
    });
    setState(() {});
    widget.changed();

    if (mounted) {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Property created'),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your property is saved. Share this joining code only with the tenant you want to invite. It will not be shown again.'),
              const SizedBox(height: 16),
              Container(width: double.infinity, padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFFFF0E5), borderRadius: BorderRadius.circular(14)),
                child: SelectableText(code, textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 22, letterSpacing: 2, fontWeight: FontWeight.w900))),
            ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close')),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: code));
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(content: Text('Joining code copied.')));
                }
              },
              style: FilledButton.styleFrom(backgroundColor: _o),
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy code'),
            ),
          ],
        ),
      );
    }
  } on FunctionException catch (error) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Property save failed: ${error.details}')));
  } catch (_) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content:Text('Property could not be saved. Check your connection and try again.')));
  }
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

class _ResidentialJoinRequestsPage extends StatefulWidget {
  final List<Map<String,String>> properties;
  const _ResidentialJoinRequestsPage({required this.properties});
  @override State<_ResidentialJoinRequestsPage> createState()=>_ResidentialJoinRequestsPageState();
}

class _ResidentialJoinRequestsPageState extends State<_ResidentialJoinRequestsPage> {
  bool _loading=true;
  String? _error;
  final List<Map<String,dynamic>> _requests=[];
  @override void initState(){super.initState();_load();}

  Future<void> _load() async {
    if(mounted)setState(()=>_loading=true);
    _requests.clear();
    final propertyRows=widget.properties.where((p)=>(p['id']??'').isNotEmpty).toList();
    if(propertyRows.isEmpty){
      if(mounted)setState(()=>_loading=false);
      return;
    }
    try {
      for(final property in propertyRows){
        final result=await Supabase.instance.client.functions.invoke(
          'nook-property-access',
          body:{'action':'list_join_requests','property_id':property['id']},
        );
        if(result.status<200||result.status>=300||result.data is! Map)continue;
        final data=Map<String,dynamic>.from(result.data as Map);
        final units=(data['units'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        final beds=(data['available_beds'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        for(final raw in (data['requests'] as List? ?? [])){
          final request=Map<String,dynamic>.from(raw as Map);
          request['property_id']=property['id'];
          request['property_name']=property['name']??'Property';
          request['mode']=data['mode']??'normal_rental';
          request['units']=units;
          request['available_beds']=beds;
          _requests.add(request);
        }
      }
      if(mounted)setState(()=>_loading=false);
    }catch(_){
      if(mounted)setState(()=>_loading=false);
      _error='Joining requests could not be refreshed.';
    }
  }

  void _toast(String value){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(value)));
  }

  Future<void> _reject(Map<String,dynamic> request) async {
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Reject tenant request?'),
      content:Text('Reject the request from '+(request['tenant']?['display_name']?.toString()??'this tenant')+'?'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:Colors.red),
          onPressed:()=>Navigator.pop(c,true),child:const Text('Reject')),
      ],
    ));
    if(yes==true)await _decide(request,'reject');
  }

  Future<void> _approve(Map<String,dynamic> request) async {
    final units=(request['units'] as List? ?? []).cast<Map<String,dynamic>>();
    final beds=(request['available_beds'] as List? ?? []).cast<Map<String,dynamic>>();
    if(units.isEmpty){_toast('Add an active room or unit before approving this tenant.');return;}
    final mode=request['mode']?.toString()??'normal_rental';
    String selectedUnit=units.first['id'].toString();
    String? selectedBed;
    if(mode=='hostel_pg'){
      if(beds.isEmpty){_toast('No vacant beds are available.');return;}
      selectedUnit=beds.first['room_unit_id'].toString();
      selectedBed=beds.first['id'].toString();
    }
    final rent=TextEditingController(text:(units.firstWhere((u)=>u['id'].toString()==selectedUnit)['base_rent']??0).toString());
    final deposit=TextEditingController(text:'0');
    final form=GlobalKey<FormState>();
    final result=await showDialog<Map<String,String>>(context:context,builder:(c)=>StatefulBuilder(
      builder:(c,refresh)=>AlertDialog(
        title:const Text('Approve & activate tenant'),
        content:Form(key:form,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          DropdownButtonFormField<String>(
            value:selectedUnit,isExpanded:true,decoration:const InputDecoration(labelText:'Flat / room'),
            items:units.map((u)=>DropdownMenuItem(value:u['id'].toString(),child:Text(u['label'].toString()))).toList(),
            onChanged:(v){
              if(v==null)return;
              refresh((){
                selectedUnit=v;
                rent.text=(units.firstWhere((u)=>u['id'].toString()==v)['base_rent']??0).toString();
                if(mode=='hostel_pg'){
                  final available=beds.where((b)=>b['room_unit_id'].toString()==v).toList();
                  selectedBed=available.isEmpty?null:available.first['id'].toString();
                }
              });
            },
          ),
          if(mode=='hostel_pg')DropdownButtonFormField<String>(
            value:selectedBed,isExpanded:true,decoration:const InputDecoration(labelText:'Vacant bed'),
            items:beds.where((b)=>b['room_unit_id'].toString()==selectedUnit).map((b)=>
              DropdownMenuItem(value:b['id'].toString(),child:Text(b['label'].toString()))).toList(),
            onChanged:(v)=>refresh(()=>selectedBed=v),
          ),
          TextFormField(controller:rent,keyboardType:const TextInputType.numberWithOptions(decimal:true),
            decoration:const InputDecoration(labelText:'Monthly rent (₹)'),
            validator:(v){final n=double.tryParse(v??'');return n==null||n<0?'Enter a valid amount':null;}),
          TextFormField(controller:deposit,keyboardType:const TextInputType.numberWithOptions(decimal:true),
            decoration:const InputDecoration(labelText:'Security deposit (₹)'),
            validator:(v){final n=double.tryParse(v??'');return n==null||n<0?'Enter a valid amount':null;}),
        ]))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
          FilledButton(style:FilledButton.styleFrom(backgroundColor:_o),onPressed:(){
            if(!(form.currentState?.validate()??false))return;
            if(mode=='hostel_pg'&&selectedBed==null)return;
            Navigator.pop(c,{'unit':selectedUnit,'bed':selectedBed??'','rent':rent.text.trim(),'deposit':deposit.text.trim()});
          },child:const Text('Approve')),
        ],
      ),
    ));
    rent.dispose();deposit.dispose();
    if(result==null)return;
    await _decide(request,'approve',unitId:result['unit'],
      bedId:result['bed']!.isEmpty?null:result['bed'],
      rent:double.tryParse(result['rent']!)??0,
      deposit:double.tryParse(result['deposit']!)??0);
  }

  Future<void> _decide(Map<String,dynamic> request,String decision,{
    String? unitId,String? bedId,double rent=0,double deposit=0,
  }) async {
    try{
      final result=await Supabase.instance.client.functions.invoke('nook-property-access',body:{
        'action':'decide_join_request','request_id':request['id'],'decision':decision,
        'unit_id':unitId,'bed_id':bedId,'rent_amount':rent,'security_deposit':deposit,
      });
      if(result.status<200||result.status>=300){
        final data=result.data;
        throw Exception(data is Map?data['error']?.toString():'Request failed');
      }
      _toast(decision=='approve'?'Tenant approved and membership activated.':'Tenant request rejected.');
      await _load();
    }on FunctionException catch(e){
      _toast('Action failed: '+e.details.toString());
    }catch(e){
      _toast(e.toString().replaceFirst('Exception: ',''));
    }
  }

  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:_bg,
    appBar:AppBar(backgroundColor:_bg,title:const Text('Tenant joining requests'),
      actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh))]),
    body:_loading?const Center(child:CircularProgressIndicator(color:_o)):
      widget.properties.where((p)=>(p['id']??'').isNotEmpty).isEmpty
        ?const Center(child:Padding(padding:EdgeInsets.all(25),
          child:Text('Create a cloud property first. Then tenants can join with its secure building code.',
            textAlign:TextAlign.center,style:TextStyle(color:_muted))))
        :_error!=null?Center(child:Text(_error!,style:const TextStyle(color:_muted)))
        :RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
          Text(_requests.where((r)=>r['status']=='pending').length.toString()+' pending requests',
            style:const TextStyle(color:_ink,fontWeight:FontWeight.w900,fontSize:18)),
          const SizedBox(height:12),
          if(_requests.isEmpty)const Padding(padding:EdgeInsets.all(30),
            child:Text('No joining requests yet.',textAlign:TextAlign.center,style:TextStyle(color:_muted))),
          ..._requests.map((r){
            final tenant=Map<String,dynamic>.from(r['tenant'] as Map? ?? {});
            final status=r['status']?.toString()??'pending';
            return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Row(children:[
                  Expanded(child:Text(tenant['display_name']?.toString()??'Tenant',
                    style:const TextStyle(color:_ink,fontWeight:FontWeight.w900,fontSize:16))),
                  _status(status),
                ]),
                Text(r['property_name']?.toString()??'Property',style:const TextStyle(color:_o,fontSize:11,fontWeight:FontWeight.w800)),
                Text(tenant['email']?.toString()??'',style:const TextStyle(color:_muted,fontSize:12)),
                Text(tenant['phone']?.toString()??'',style:const TextStyle(color:_muted,fontSize:12)),
                if((r['message']?.toString()??'').isNotEmpty)Text(r['message'].toString(),
                  style:const TextStyle(color:_ink,fontSize:12)),
                if(status=='pending')Row(children:[
                  TextButton(onPressed:()=>_reject(r),child:const Text('Reject',style:TextStyle(color:Colors.red))),
                  const Spacer(),
                  FilledButton(onPressed:()=>_approve(r),
                    style:FilledButton.styleFrom(backgroundColor:_o),child:const Text('Review & approve')),
                ]),
              ]),
            ));
          }),
        ])),
  );

  Widget _status(String value)=>Container(
    padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
    decoration:BoxDecoration(color:(value=='approved'?const Color(0xFF287A55):value=='rejected'?Colors.red:_o).withValues(alpha:.1),
      borderRadius:BorderRadius.circular(20)),
    child:Text(value.toUpperCase(),style:TextStyle(
      color:value=='approved'?const Color(0xFF287A55):value=='rejected'?Colors.red:_o,
      fontSize:9,fontWeight:FontWeight.w900)),
  );
}


class _OwnerListingEditorScreen extends StatefulWidget {
 final Map<String,String> property;
 const _OwnerListingEditorScreen({required this.property});
 @override State<_OwnerListingEditorScreen> createState()=>_OwnerListingEditorScreenState();
}
class _OwnerListingEditorScreenState extends State<_OwnerListingEditorScreen>{
 final _form=GlobalKey<FormState>();
 final _description=TextEditingController(),_bedrooms=TextEditingController(),
  _bathrooms=TextEditingController(),_area=TextEditingController(),
  _deposit=TextEditingController(text:'0'),_amenities=TextEditingController(),
  _media=TextEditingController(),_videos=TextEditingController();
 String _furnishing='unspecified';
 DateTime? _available;
 bool _saving=false;
 @override void dispose(){
  _description.dispose();_bedrooms.dispose();_bathrooms.dispose();_area.dispose();
  _deposit.dispose();_amenities.dispose();_media.dispose();_videos.dispose();super.dispose();
 }
 List<String> _split(String value)=>value.split(RegExp(r'[\n,]'))
  .map((v)=>v.trim()).where((v)=>v.isNotEmpty).toSet().toList();
 Future<void> _submit()async{
  if(!(_form.currentState?.validate()??false))return;
  final urls=_split(_media.text),videos=_split(_videos.text);
  for(final url in [...urls,...videos]){
   if(Uri.tryParse(url)==null||Uri.parse(url).scheme!='https'){
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Use complete HTTPS links for photos and videos.')));
    return;
   }
  }
  setState(()=>_saving=true);
  try{
   final payload={
    'action':'submit_listing','property_id':widget.property['id'],
    'description':_description.text.trim(),'furnished_status':_furnishing,
    'bedrooms':_bedrooms.text.trim().isEmpty?null:int.tryParse(_bedrooms.text.trim()),
    'bathrooms':_bathrooms.text.trim().isEmpty?null:int.tryParse(_bathrooms.text.trim()),
    'area_sqft':_area.text.trim().isEmpty?null:double.tryParse(_area.text.trim()),
    'security_deposit':double.tryParse(_deposit.text.trim())??0,
    'amenities':_split(_amenities.text),'media_urls':urls,'video_urls':videos,
    'available_from':_available?.toIso8601String().substring(0,10),
   };
   final result=await Supabase.instance.client.functions.invoke('nook-marketplace',body:payload);
   if(result.status<200||result.status>=300){
    final data=result.data;
    throw Exception(data is Map?data['error']?.toString():'Listing submission failed');
   }
   if(!mounted)return;
   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
    content:Text('Listing submitted to NOOK for review. It will be public only after approval.')));
   Navigator.pop(context);
  }on FunctionException catch(e){
   if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Submission failed: ${e.details}')));
  }catch(e){
   if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString().replaceFirst('Exception: ',''))));
  }finally{if(mounted)setState(()=>_saving=false);}
 }
 Widget _field(TextEditingController c,String label,{int lines=1,bool numeric=false,String? Function(String?)? validator}){
  return Padding(padding:const EdgeInsets.only(bottom:12),child:TextFormField(
   controller:c,maxLines:lines,keyboardType:numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
   validator:validator,
   decoration:InputDecoration(labelText:label,alignLabelWithHint:lines>1,filled:true,fillColor:Colors.white,
    border:OutlineInputBorder(borderRadius:BorderRadius.circular(13))),
  ));
 }
 @override Widget build(BuildContext context)=>Scaffold(
  backgroundColor:_bg,
  appBar:AppBar(backgroundColor:_bg,title:const Text('Prepare property listing')),
  bottomNavigationBar:SafeArea(child:Padding(padding:const EdgeInsets.all(14),
   child:SizedBox(height:52,child:FilledButton(
    style:FilledButton.styleFrom(backgroundColor:_o),
    onPressed:_saving?null:_submit,
    child:Text(_saving?'Submitting…':'Submit for NOOK review'))))),
  body:Form(key:_form,child:ListView(padding:const EdgeInsets.fromLTRB(18,8,18,24),children:[
   Text(widget.property['name']??'Property',style:const TextStyle(color:_ink,fontSize:22,fontWeight:FontWeight.w900)),
   Text(widget.property['detail']??'',style:const TextStyle(color:_muted,fontSize:11)),
   const SizedBox(height:14),
   const Text('LISTING INFORMATION',style:TextStyle(color:_muted,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.3)),
   const SizedBox(height:10),
   _field(_description,'Property description',lines:5,
    validator:(v)=>v==null||v.trim().length<20?'Add at least 20 characters describing the property':null),
   DropdownButtonFormField<String>(value:_furnishing,decoration:const InputDecoration(labelText:'Furnishing'),
    items:const [
     DropdownMenuItem(value:'unspecified',child:Text('Not specified')),
     DropdownMenuItem(value:'unfurnished',child:Text('Unfurnished')),
     DropdownMenuItem(value:'semi_furnished',child:Text('Semi furnished')),
     DropdownMenuItem(value:'fully_furnished',child:Text('Fully furnished')),
    ],onChanged:(v){if(v!=null)setState(()=>_furnishing=v);}),
   const SizedBox(height:12),
   Row(children:[
    Expanded(child:_field(_bedrooms,'Bedrooms',numeric:true)),
    const SizedBox(width:10),Expanded(child:_field(_bathrooms,'Bathrooms',numeric:true)),
   ]),
   _field(_area,'Area in sq. ft.',numeric:true),
   _field(_deposit,'Security deposit (₹)',numeric:true,
    validator:(v){final n=double.tryParse(v??'');return n==null||n<0?'Enter a valid non-negative amount':null;}),
   ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.calendar_today_outlined,color:_o),
    title:Text(_available==null?'Availability date (optional)':_available!.toLocal().toString().substring(0,10)),
    trailing:TextButton(onPressed:()async{
      final d=await showDatePicker(context:context,firstDate:DateTime.now(),
       lastDate:DateTime.now().add(const Duration(days:365)),initialDate:_available??DateTime.now());
      if(d!=null)setState(()=>_available=d);
    },child:const Text('Choose')),
   ),
   const Divider(height:26),
   const Text('AMENITIES & MEDIA',style:TextStyle(color:_muted,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.3)),
   const SizedBox(height:8),
   _field(_amenities,'Amenities (comma separated)',lines:2),
   _field(_media,'Photo HTTPS URLs (one per line)',lines:3),
   if(_media.text.trim().isNotEmpty&&Uri.tryParse(_media.text.trim().split(RegExp(r'[\n,]')).first.trim())?.scheme=='https')
    Container(height:150,decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14)),
     clipBehavior:Clip.antiAlias,child:Image.network(_media.text.trim().split(RegExp(r'[\n,]')).first.trim(),
      fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Center(child:Text('Image preview unavailable')))),
   _field(_videos,'Video HTTPS URLs (one per line)',lines:2),
   const SizedBox(height:14),
   Container(padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(13)),
    child:const Text('Submitting sends this listing to NOOK moderation. It is not visible in Discover until an authorised Admin publishes it.',
     style:TextStyle(color:_ink,fontSize:11,height:1.45))),
  ])),
 );
}

class _ResidentialBillingScreen extends StatefulWidget{
 final List<Map<String,String>> tenants;
 const _ResidentialBillingScreen({required this.tenants});
 @override State<_ResidentialBillingScreen> createState()=>_ResidentialBillingScreenState();
}
class _ResidentialBillingScreenState extends State<_ResidentialBillingScreen>{
 int _tab=0;
 bool _loading=true;
 String _search='';
 List<Map<String,dynamic>> _bills=[];
 List<Map<String,String>> _due=[];
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{
  if(mounted)setState(()=>_loading=true);
  try{
   final client=Supabase.instance.client;
   final ids=widget.tenants.map((t)=>t['id']??'').where((x)=>x.isNotEmpty).toList();
   final billRows=ids.isEmpty?[]:await client.from('bills')
    .select('id,membership_id,period_start,status,total_amount')
    .inFilter('membership_id',ids)
    .gte('period_start',DateTime(DateTime.now().year,DateTime.now().month,1).toIso8601String().substring(0,10))
    .lte('period_start',DateTime(DateTime.now().year,DateTime.now().month,DateTime.now().day).toIso8601String().substring(0,10));
   final bills=(billRows as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   final billed=bills.map((b)=>b['membership_id'].toString()).toSet();
   final today=DateTime.now().day;
   final due=widget.tenants.where((t){
    final start=DateTime.tryParse(t['startDate']??'');
    return start!=null&&start.day==today&&!billed.contains(t['id']);
   }).toList();
   if(mounted)setState((){_bills=bills;_due=due;_loading=false;});
  }catch(_){
   if(mounted)setState(()=>_loading=false);
  }
 }
 Future<void> _create(Map<String,String> tenant)async{
  final rent=TextEditingController(text:tenant['rent']??'0');
  final electricity=TextEditingController(text:'0');
  final other=TextEditingController(text:'0');
  final key=GlobalKey<FormState>();
  final dueDate=DateTime.now().add(const Duration(days:7));
  final result=await showDialog<List<String>>(context:context,builder:(c)=>AlertDialog(
   title:Text('Create bill • ${tenant['name']??'Tenant'}'),
   content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    Text('${tenant['property']??'Property'} • ${tenant['unit']??'Unit'}',
     style:const TextStyle(color:_muted,fontSize:11)),
    _field(rent,'Monthly rent (₹)',numeric:true),
    _field(electricity,'Electricity charges (₹)',numeric:true),
    _field(other,'Other charges (₹)',numeric:true),
    const Text('Billing period: current calendar month',style:TextStyle(color:_muted,fontSize:10)),
   ]))),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
    FilledButton(style:FilledButton.styleFrom(backgroundColor:_o),onPressed:(){
     if(key.currentState!.validate())Navigator.pop(c,[rent.text.trim(),electricity.text.trim(),other.text.trim()]);
    },child:const Text('Create bill')),
   ],
  ));
  rent.dispose();electricity.dispose();other.dispose();
  if(result==null)return;
  final values=result.map((x)=>double.tryParse(x)??-1).toList();
  if(values.any((x)=>x<0)){_toast('Charges must be valid non-negative amounts.');return;}
  final now=DateTime.now(),start=DateTime(now.year,now.month,1),end=DateTime(now.year,now.month+1,0);
  try{
   await Supabase.instance.client.rpc('nook_create_residential_bill',params:{
    'p_membership_id':tenant['id'],
    'p_owner_id':Supabase.instance.client.auth.currentUser!.id,
    'p_period_start':start.toIso8601String().substring(0,10),
    'p_period_end':end.toIso8601String().substring(0,10),
    'p_due_date':dueDate.toIso8601String().substring(0,10),
    'p_rent_amount':values[0],
    'p_utility_amount':values[1],
    'p_fees_amount':values[2],
    'p_credits_amount':0,
   });
   _toast('Bill created and saved.');
   await _load();
  }on PostgrestException catch(e){
   _toast(e.message);
   await _load();
  }catch(_){_toast('Bill could not be created. Please try again.');}
 }
 void _toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Widget _field(TextEditingController c,String label,{bool numeric=false})=>Padding(
  padding:const EdgeInsets.only(bottom:10),
  child:TextFormField(controller:c,
   keyboardType:numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
   validator:(v){final n=double.tryParse(v??'');return n==null||n<0?'Enter a valid non-negative amount':null;},
   decoration:InputDecoration(labelText:label,filled:true,fillColor:Colors.white,
    border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)))),
 );

 Widget _tenantCard(Map<String,String> t,{bool due=false}){
  return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(13),child:Row(children:[
   CircleAvatar(backgroundColor:const Color(0xFFFFE5D2),
    child:Text((t['name']??'T').trim().isEmpty?'T':(t['name']??'T').trim()[0].toUpperCase(),
     style:const TextStyle(color:_o,fontWeight:FontWeight.w900))),
   const SizedBox(width:10),
   Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(t['name']??'Tenant',style:const TextStyle(color:_ink,fontWeight:FontWeight.w900)),
    Text('${t['property']??'Property'} • ${t['unit']??'Unit'}',
     style:const TextStyle(color:_muted,fontSize:10)),
    Text('Rent ₹${t['rent']??'0'} • ${t['phone']??''}',
     style:const TextStyle(color:_muted,fontSize:10)),
   ])),
   if(due)FilledButton(onPressed:()=>_create(t),
    style:FilledButton.styleFrom(backgroundColor:_o),child:const Text('Make bill'))
   else IconButton(onPressed:()=>_create(t),icon:const Icon(Icons.add_circle_outline,color:_o)),
  ])));
 }
 Widget _billList()=>ListView(padding:const EdgeInsets.all(15),children:[
  Row(children:[
   Expanded(child:Text('Auto-created / Pending  (${_due.length})',
    style:const TextStyle(color:_ink,fontSize:17,fontWeight:FontWeight.w900))),
   IconButton(onPressed:_load,icon:const Icon(Icons.refresh,color:_o)),
  ]),
  const Text('Tenants whose monthly billing day is today and who do not yet have a bill for this month.',
   style:TextStyle(color:_muted,fontSize:11)),
  const SizedBox(height:10),
  if(_due.isEmpty)const Padding(padding:EdgeInsets.all(22),
   child:Text('No tenant billing cycles are due today.',textAlign:TextAlign.center,
    style:TextStyle(color:_muted))),
  ..._due.map((t)=>_tenantCard(t,due:true)),
 ]);
 Widget _manualList()=>ListView(padding:const EdgeInsets.all(15),children:[
  const Text('Manual bill creation',style:TextStyle(color:_ink,fontSize:17,fontWeight:FontWeight.w900)),
  const SizedBox(height:5),
  const Text('Search a tenant or select any active rental membership.',style:TextStyle(color:_muted,fontSize:11)),
  const SizedBox(height:12),
  TextField(onChanged:(v)=>setState(()=>_search=v),decoration:InputDecoration(
   hintText:'Search by tenant, property or flat',
   prefixIcon:const Icon(Icons.search,color:_o),filled:true,fillColor:Colors.white,
   border:OutlineInputBorder(borderRadius:BorderRadius.circular(13)))),
  const SizedBox(height:10),
  ...widget.tenants.where((t){
   final q=_search.toLowerCase();
   return q.isEmpty||['name','property','unit','phone'].any((k)=>(t[k]??'').toLowerCase().contains(q));
  }).map((t)=>_tenantCard(t)),
 ]);
 @override Widget build(BuildContext context)=>Column(children:[
  Padding(padding:const EdgeInsets.fromLTRB(16,14,16,8),child:Row(children:[
   const Expanded(child:Text('Make Bill',style:TextStyle(color:_ink,fontSize:23,fontWeight:FontWeight.w900))),
   Text('${_due.length} due today',style:const TextStyle(color:_o,fontSize:11,fontWeight:FontWeight.w900)),
  ])),
  Padding(padding:const EdgeInsets.symmetric(horizontal:16),child:SegmentedButton<int>(
   segments:const [
    ButtonSegment(value:0,label:Text('Auto-Created / Pending')),
    ButtonSegment(value:1,label:Text('Manual')),
   ],
   selected:{_tab},onSelectionChanged:(v)=>setState(()=>_tab=v.first),
  )),
  Expanded(child:_loading?const Center(child:CircularProgressIndicator(color:_o)):
   _tab==0?_billList():_manualList()),
 ]);
}

class _ResidentialPaymentReviewScreen extends StatefulWidget{
 final List<Map<String,String>> tenants;
 const _ResidentialPaymentReviewScreen({required this.tenants});
 @override State<_ResidentialPaymentReviewScreen> createState()=>_ResidentialPaymentReviewScreenState();
}
class _ResidentialPaymentReviewScreenState extends State<_ResidentialPaymentReviewScreen>{
 bool _loading=true;String? _error;
 List<Map<String,dynamic>> _submissions=[];
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{
  if(mounted)setState(()=>_loading=true);
  try{
   final ids=widget.tenants.map((t)=>t['id']??'').where((x)=>x.isNotEmpty).toList();
   final billRows=ids.isEmpty?[]:await Supabase.instance.client.from('bills')
    .select('id,membership_id,period_start,total_amount')
    .inFilter('membership_id',ids);
   final bills=(billRows as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   final billIds=bills.map((b)=>b['id'].toString()).toList();
   final raw=billIds.isEmpty?[]:await Supabase.instance.client.from('payment_submissions')
    .select('id,bill_id,tenant_id,amount,method,reference,proof_url,payer_note,status,created_at')
    .inFilter('bill_id',billIds).eq('status','pending').order('created_at',ascending:false);
   final byBill=<String,Map<String,dynamic>>{for(final b in bills)b['id'].toString():b};
   final rows=<Map<String,dynamic>>[];
   for(final x in raw as List){
    final p=Map<String,dynamic>.from(x as Map);
    final b=byBill[p['bill_id'].toString()];
    if(b==null)continue;
    final tenant=widget.tenants.where((t)=>t['id']==b['membership_id'].toString()).toList();
    rows.add({...p,'period_start':b['period_start'],'tenant':tenant.isEmpty?'Tenant':tenant.first['name']??'Tenant',
      'unit':tenant.isEmpty?'':tenant.first['unit']??'','property':tenant.isEmpty?'':tenant.first['property']??''});
   }
   if(mounted)setState((){_submissions=rows;_error=null;_loading=false;});
  }catch(_){if(mounted)setState((){_loading=false;_error='Payment evidence could not be loaded. Refresh and try again.';});}
 }
 void _toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<void> _review(Map<String,dynamic> p,String decision)async{
  final note=TextEditingController();
  final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
   title:Text(decision=='verified'?'Verify payment?':'Reject payment evidence?'),
   content:Column(mainAxisSize:MainAxisSize.min,children:[
    Text('Tenant: '+p['tenant'].toString()+' • '+p['unit'].toString()),
    Text('Amount received: Rs. '+(p['amount'] as num).toStringAsFixed(2)),
    _field(note,'Note for record'),
   ]),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
    FilledButton(style:FilledButton.styleFrom(backgroundColor:decision=='verified'?_o:Colors.red),
     onPressed:()=>Navigator.pop(c,true),child:Text(decision=='verified'?'Verify':'Reject')),
   ],
  ));
  final noteText=note.text.trim();note.dispose();if(yes!=true)return;
  try{
   await Supabase.instance.client.rpc('nook_review_payment_evidence',params:{
    'p_payment_id':p['id'],'p_owner_id':Supabase.instance.client.auth.currentUser!.id,
    'p_decision':decision,'p_owner_note':noteText,
   });
   _toast(decision=='verified'?'Payment verified. Bill balance updated.':'Payment evidence rejected.');
   await _load();
  }on PostgrestException catch(e){_toast(e.message);}
  catch(_){_toast('Payment review could not be completed.');}
 }
 Widget _field(TextEditingController c,String label)=>TextField(controller:c,maxLines:2,
  decoration:InputDecoration(labelText:label,border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))));
 @override Widget build(BuildContext context)=>Scaffold(
  backgroundColor:_bg,
  appBar:AppBar(backgroundColor:_bg,title:const Text('Payment verification'),
   actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh))]),
  body:_loading?const Center(child:CircularProgressIndicator(color:_o)):
   _error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
    Text(_error!,style:const TextStyle(color:_muted)),TextButton(onPressed:_load,child:const Text('Retry')),
   ])):RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(15),children:[
    Text(_submissions.length.toString()+' pending payment submissions',
     style:const TextStyle(color:_ink,fontSize:18,fontWeight:FontWeight.w900)),
    const SizedBox(height:10),
    if(_submissions.isEmpty)const Padding(padding:EdgeInsets.all(25),
     child:Text('No pending payment evidence.',textAlign:TextAlign.center,style:TextStyle(color:_muted))),
    ..._submissions.map((p)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),
     child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Row(children:[Expanded(child:Text(p['tenant'].toString(),style:const TextStyle(color:_ink,fontWeight:FontWeight.w900))),
       Text('Rs. '+(p['amount'] as num).toStringAsFixed(2),style:const TextStyle(color:_o,fontWeight:FontWeight.w900))]),
      Text(p['property'].toString()+' • '+p['unit'].toString()+' • '+p['period_start'].toString(),
       style:const TextStyle(color:_muted,fontSize:10)),
      const SizedBox(height:5),
      Text('Method: '+p['method'].toString()+' • Reference: '+(p['reference']?.toString()??'—'),
       style:const TextStyle(color:_muted,fontSize:11)),
      if((p['payer_note']?.toString()??'').isNotEmpty)Text(p['payer_note'].toString(),
       style:const TextStyle(color:_ink,fontSize:11)),
      if((p['proof_url']?.toString()??'').startsWith('https://'))
       Padding(padding:const EdgeInsets.symmetric(vertical:10),
        child:SizedBox(height:150,child:Image.network(p['proof_url'].toString(),fit:BoxFit.contain,
         errorBuilder:(_,__,___)=>const Text('Payment proof link could not be opened.',style:TextStyle(color:_muted,fontSize:10))))),
      Row(children:[
       TextButton(onPressed:()=>_review(p,'rejected'),
        child:const Text('Reject',style:TextStyle(color:Colors.red))),
       const Spacer(),
       FilledButton(onPressed:()=>_review(p,'verified'),
        style:FilledButton.styleFrom(backgroundColor:_o),child:const Text('Verify payment')),
      ]),
     ])))),
   ])),
 );
}
