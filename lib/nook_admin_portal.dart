import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _adminInk=Color(0xFF292521),_adminOrange=Color(0xFFF07832),
  _adminCream=Color(0xFFFFF8EF),_adminMuted=Color(0xFF81766C),
  _adminLine=Color(0xFFE8DFD3);

class NookAdminPortalScreen extends StatefulWidget {
  const NookAdminPortalScreen({super.key});
  @override State<NookAdminPortalScreen> createState()=>_NookAdminPortalScreenState();
}
class _NookAdminPortalScreenState extends State<NookAdminPortalScreen> {
  final _email=TextEditingController(),_password=TextEditingController();
  bool _loading=false,_visible=false,_authorised=false;
  int _tab=0;
  String? _error;
  Map<String,dynamic> _metrics={};
  List<Map<String,dynamic>> _properties=[],_providers=[],_users=[],_bookings=[],_plans=[],_subscriptionRequests=[],_subscriptions=[],_invoices=[];

  @override void initState(){super.initState();_restore();}
  @override void dispose(){_email.dispose();_password.dispose();super.dispose();}

  Future<void> _restore() async {
    final user=Supabase.instance.client.auth.currentUser;
    if(user==null)return;
    await _verify();
  }
  Future<void> _login() async {
    if(!_email.text.trim().contains('@')||_password.text.isEmpty){
      setState(()=>_error='Enter your authorised admin email and password.');return;
    }
    setState(()=>_loading=true);
    try{
      await Supabase.instance.client.auth.signInWithPassword(
        email:_email.text.trim(),password:_password.text);
      await _verify();
    }on AuthException catch(e){
      if(mounted)setState(()=>_error=e.message);
    }catch(_){
      if(mounted)setState(()=>_error='Admin sign-in failed. Please try again.');
    }finally{if(mounted)setState(()=>_loading=false);}
  }
  Future<void> _verify() async {
    final client=Supabase.instance.client;
    final user=client.auth.currentUser;
    if(user==null)return;
    try{
      final rows=await client.from('user_roles').select('role').eq('user_id',user.id);
      final authorised=(rows as List).any((r)=>r['role']=='admin');
      if(!authorised){
        await client.auth.signOut();
        if(mounted)setState(()=>_error='This account does not have NOOK company admin permissions.');
        return;
      }
      if(mounted)setState(()=>_authorised=true);
      await _load();
    }catch(_){
      if(mounted)setState(()=>_error='Admin permission could not be verified.');
    }
  }
  Future<void> _load() async {
    if(mounted)setState(()=>_loading=true);
    try{
      final client=Supabase.instance.client;
      final response=await client.functions.invoke('nook-admin',body:{'action':'overview'});
      if(response.status<200||response.status>=300||response.data is! Map){
        throw Exception('Admin overview could not be loaded');
      }
      final data=Map<String,dynamic>.from(response.data as Map);
      final queueResponse=await client.functions.invoke('nook-admin',body:{'action':'list_queues'});
      if(queueResponse.status<200||queueResponse.status>=300||queueResponse.data is! Map){
        throw Exception('Admin queues could not be loaded');
      }
      final queues=Map<String,dynamic>.from(queueResponse.data as Map);
      final subscriptionResponse=await client.functions.invoke('nook-admin',body:{'action':'subscription_queue'});
      if(subscriptionResponse.status<200||subscriptionResponse.status>=300||subscriptionResponse.data is! Map){
        throw Exception('Subscription queues could not be loaded');
      }
      final subscriptionData=Map<String,dynamic>.from(subscriptionResponse.data as Map);
      if(mounted)setState((){
        _metrics=Map<String,dynamic>.from(data['metrics'] as Map? ?? {});
        _properties=(queues['properties'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _providers=(queues['providers'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _users=(queues['users'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _bookings=(queues['bookings'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _plans=(subscriptionData['plans'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _subscriptionRequests=(subscriptionData['requests'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _subscriptions=(subscriptionData['subscriptions'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _invoices=(subscriptionData['invoices'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _error=null;_loading=false;
      });
    }on FunctionException catch(e){
      if(mounted)setState(()=>_loading=false);
      _error='Admin data failed to load: ${e.details}';
    }catch(_){
      if(mounted)setState(()=>_loading=false);
      _error='Admin data could not be loaded. Refresh and try again.';
    }
  }
  Future<void> _moderateListing(Map<String,dynamic> p,String status) async {
    final yes=await _confirm('Update listing status?', 'Set ${p["name"]} to ${status.toUpperCase()}?');
    if(yes!=true)return;
    await _action('moderate_listing',{'property_id':p['id'],'status':status},
      'Listing status updated.');
  }
  Future<void> _moderateProvider(Map<String,dynamic> p,String status) async {
    final yes=await _confirm('Update provider verification?', 'Set ${p["business_name"]} to ${status.toUpperCase()}?');
    if(yes!=true)return;
    await _action('moderate_provider',{'provider_id':p['id'],'status':status},
      'Provider verification updated.');
  }
  Future<bool?> _confirm(String title,String body)=>showDialog<bool>(
    context:context,builder:(c)=>AlertDialog(title:Text(title),content:Text(body),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_adminOrange),
          onPressed:()=>Navigator.pop(c,true),child:const Text('Confirm')),
      ]));
  Future<void> _action(String action,Map<String,dynamic> body,String success) async {
    try{
      final response=await Supabase.instance.client.functions.invoke('nook-admin',body:{'action':action,...body});
      if(response.status<200||response.status>=300){
        final d=response.data;
        throw Exception(d is Map?d['error']?.toString():'Action failed');
      }
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(success)));
      await _load();
    }on FunctionException catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.details.toString())));
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString().replaceFirst('Exception: ',''))));
    }
  }
  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if(mounted)setState(()=>_authorised=false);
  }


  Future<void> _savePlan([Map<String,dynamic>? existing])async{
    final name=TextEditingController(text:existing?['name']?.toString()??'');
    final description=TextEditingController(text:existing?['description']?.toString()??'');
    final monthly=TextEditingController(text:(existing?['monthly_price']??0).toString());
    final yearly=TextEditingController(text:(existing?['yearly_price']??0).toString());
    final maxUnits=TextEditingController(text:existing?['max_units']?.toString()??'');
    final maxStaff=TextEditingController(text:existing?['max_staff']?.toString()??'');
    String workspace=existing?['workspace_type']?.toString()??'residential';
    bool active=(existing?['is_active']??true)==true;
    final key=GlobalKey<FormState>();
    final result=await showDialog<List<String>>(context:context,builder:(c)=>StatefulBuilder(
      builder:(c,refresh)=>AlertDialog(
        title:Text(existing==null?'Create subscription plan':'Edit subscription plan'),
        content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          DropdownButtonFormField<String>(value:workspace,decoration:const InputDecoration(labelText:'Workspace'),
            items:const [DropdownMenuItem(value:'residential',child:Text('Residential')),DropdownMenuItem(value:'hostel',child:Text('Hostel'))],
            onChanged:(v){if(v!=null)refresh(()=>workspace=v);}),
          _adminField(name,'Plan name'),
          _adminField(description,'Description',lines:2),
          _adminField(monthly,'Monthly price (INR)',numeric:true),
          _adminField(yearly,'Yearly price (INR)',numeric:true),
          _adminField(maxUnits,'Maximum units / beds (blank = unlimited)',numeric:true,required:false),
          _adminField(maxStaff,'Maximum staff (blank = unlimited)',numeric:true,required:false),
          SwitchListTile(value:active,onChanged:(v)=>refresh(()=>active=v),title:const Text('Plan active')),
        ]))),
        actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
          FilledButton(style:FilledButton.styleFrom(backgroundColor:_adminOrange),onPressed:(){
            if(!key.currentState!.validate())return;
            Navigator.pop(c,[workspace,name.text.trim(),description.text.trim(),monthly.text.trim(),yearly.text.trim(),maxUnits.text.trim(),maxStaff.text.trim(),active.toString()]);
          },child:const Text('Save plan'))],
      ),
    ));
    name.dispose();description.dispose();monthly.dispose();yearly.dispose();maxUnits.dispose();maxStaff.dispose();
    if(result==null)return;
    final monthlyValue=double.tryParse(result[3])??-1,yearlyValue=double.tryParse(result[4])??-1;
    final units=result[5].isEmpty?null:int.tryParse(result[5]),staffCount=result[6].isEmpty?null:int.tryParse(result[6]);
    if(monthlyValue<0||yearlyValue<0||(result[5].isNotEmpty&&(units==null||units<1))||
      (result[6].isNotEmpty&&(staffCount==null||staffCount<0))){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Check prices and usage limits.')));return;
    }
    await _adminAction('save_plan',{
      'plan_id':existing?['id'],'workspace_type':result[0],'name':result[1],
      'description':result[2],'monthly_price':monthlyValue,'yearly_price':yearlyValue,
      'max_units':units,'max_staff':staffCount,'is_active':result[7]=='true',
    },'Subscription plan saved.');
  }
  Widget _adminField(TextEditingController c,String label,{int lines=1,bool numeric=false,bool required=true})=>Padding(
    padding:const EdgeInsets.only(bottom:9),child:TextFormField(controller:c,maxLines:lines,
      keyboardType:numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
      validator:(v){
        if(!required&&(v==null||v.trim().isEmpty))return null;
        if(v==null||v.trim().isEmpty)return 'Required';
        if(numeric&&(double.tryParse(v)==null||(double.tryParse(v)??-1)<0))return 'Enter a valid number';
        return null;
      },
      decoration:InputDecoration(labelText:label,border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)))));
  Future<void> _adminAction(String action,Map<String,dynamic> data,String success)async{
    try{
      final response=await Supabase.instance.client.functions.invoke('nook-admin',body:{'action':action,...data});
      if(response.status<200||response.status>=300){
        final body=response.data;throw Exception(body is Map?body['error']?.toString():'Admin action failed');
      }
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(success)));
      await _load();
    }on FunctionException catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.details.toString())));
    }catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.toString().replaceFirst('Exception: ',''))));
    }
  }
  Future<void> _reviewSubscription(Map<String,dynamic> request,String decision)async{
    final yes=await _confirm(decision=='approve'?'Approve plan request?':'Reject plan request?',
      'Property ID: '+request['property_id'].toString());
    if(yes!=true)return;
    await _adminAction('review_subscription_request',{
      'request_id':request['id'],'decision':decision,
    },decision=='approve'?'Plan approved. Invoice is now awaiting manual payment recording.':'Plan request rejected.');
  }
  Future<void> _recordInvoice(Map<String,dynamic> invoice)async{
    final reference=TextEditingController(),method=TextEditingController(text:'upi_manual');
    final key=GlobalKey<FormState>();
    final result=await showDialog<List<String>>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Record manual subscription payment'),
      content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text('Invoice '+invoice['invoice_number'].toString()+' • INR '+(invoice['amount'] as num).toStringAsFixed(2)),
        DropdownButtonFormField<String>(value:'upi_manual',decoration:const InputDecoration(labelText:'Method'),
          items:const [DropdownMenuItem(value:'upi_manual',child:Text('UPI / transfer')),DropdownMenuItem(value:'bank_transfer',child:Text('Bank transfer')),DropdownMenuItem(value:'cash',child:Text('Cash')),DropdownMenuItem(value:'other_manual',child:Text('Other'))],
          onChanged:(v){if(v!=null)method.text=v;}),
        _adminField(reference,'Transaction reference'),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_adminOrange),onPressed:(){
          if(key.currentState!.validate())Navigator.pop(c,[reference.text.trim(),method.text]);
        },child:const Text('Confirm payment received'))],
    ));
    reference.dispose();method.dispose();if(result==null)return;
    await _adminAction('record_subscription_payment',{
      'invoice_id':invoice['id'],'payment_method':result[1],'payment_reference':result[0],
    },'Manual payment recorded and subscription activated.');
  }
  Widget _subscriptionsPage()=>ListView(padding:const EdgeInsets.all(16),children:[
    Row(children:[
      const Expanded(child:Text('Subscription management',style:TextStyle(color:_adminInk,fontSize:20,fontWeight:FontWeight.w900))),
      FilledButton.icon(onPressed:()=>_savePlan(),style:FilledButton.styleFrom(backgroundColor:_adminOrange),
        icon:const Icon(Icons.add,size:16),label:const Text('New plan')),
    ]),
    const SizedBox(height:10),
    const Text('CONFIGURABLE PLANS',style:TextStyle(color:_adminMuted,fontWeight:FontWeight.w900,fontSize:10,letterSpacing:1.2)),
    ..._plans.map((p)=>Card(color:Colors.white,child:ListTile(
      title:Text(p['name'].toString(),style:const TextStyle(color:_adminInk,fontWeight:FontWeight.w900)),
      subtitle:Text(p['workspace_type'].toString()+' • INR '+(p['monthly_price'] as num).toStringAsFixed(0)+'/mo • '+(p['is_active']==true?'Active':'Inactive'),
        style:const TextStyle(color:_adminMuted,fontSize:10)),
      trailing:IconButton(onPressed:()=>_savePlan(p),icon:const Icon(Icons.edit_outlined,color:_adminOrange)),
    ))),
    const SizedBox(height:12),
    const Text('OWNER PLAN REQUESTS',style:TextStyle(color:_adminMuted,fontWeight:FontWeight.w900,fontSize:10,letterSpacing:1.2)),
    ..._subscriptionRequests.map((r)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(r['billing_cycle'].toString().toUpperCase()+' • '+r['property_id'].toString(),
        style:const TextStyle(color:_adminInk,fontWeight:FontWeight.w800)),
      Text('Owner '+r['owner_id'].toString()+' • '+r['status'].toString(),
        style:const TextStyle(color:_adminMuted,fontSize:10)),
      if(r['status']=='pending')Row(children:[
        TextButton(onPressed:()=>_reviewSubscription(r,'reject'),child:const Text('Reject')),
        const Spacer(),FilledButton(onPressed:()=>_reviewSubscription(r,'approve'),
          style:FilledButton.styleFrom(backgroundColor:_adminOrange),child:const Text('Approve')),
      ]),
    ])))),
    const SizedBox(height:12),
    const Text('ISSUED INVOICES',style:TextStyle(color:_adminMuted,fontWeight:FontWeight.w900,fontSize:10,letterSpacing:1.2)),
    ..._invoices.map((i)=>Card(color:Colors.white,child:ListTile(
      title:Text(i['invoice_number'].toString(),style:const TextStyle(color:_adminInk,fontWeight:FontWeight.w800)),
      subtitle:Text('INR '+(i['amount'] as num).toStringAsFixed(2)+' • '+i['status'].toString(),
        style:const TextStyle(color:_adminMuted,fontSize:10)),
      trailing:i['status']=='issued'?TextButton(onPressed:()=>_recordInvoice(i),child:const Text('Record paid')):_pill(i['status'].toString()),
    ))),
  ]);

  @override Widget build(BuildContext context){
    if(!_authorised)return _loginPage();
    final pages=[_overview(),_listingQueue(),_providerQueue(),_usersPage(),_bookingsPage(),_subscriptionsPage()];
    return Scaffold(
      backgroundColor:_adminCream,
      appBar:AppBar(backgroundColor:_adminCream,title:const Text('NOOK Admin',
        style:TextStyle(color:_adminInk,fontWeight:FontWeight.w900)),
        actions:[
          IconButton(onPressed:_load,icon:const Icon(Icons.refresh_rounded)),
          IconButton(onPressed:_logout,icon:const Icon(Icons.logout_rounded)),
        ]),
      body:_loading?const Center(child:CircularProgressIndicator(color:_adminOrange)):
        _error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
          Text(_error!,style:const TextStyle(color:_adminMuted),textAlign:TextAlign.center),
          TextButton(onPressed:_load,child:const Text('Retry')),
        ])):SafeArea(child:pages[_tab]),
      bottomNavigationBar:NavigationBar(
        backgroundColor:Colors.white,selectedIndex:_tab,
        onDestinationSelected:(v)=>setState(()=>_tab=v),
        destinations:const [
          NavigationDestination(icon:Icon(Icons.dashboard_outlined),label:'Overview'),
          NavigationDestination(icon:Icon(Icons.apartment_outlined),label:'Listings'),
          NavigationDestination(icon:Icon(Icons.verified_user_outlined),label:'Providers'),
          NavigationDestination(icon:Icon(Icons.people_outline),label:'Users'),
          NavigationDestination(icon:Icon(Icons.handyman_outlined),label:'Bookings'),
          NavigationDestination(icon:Icon(Icons.credit_card_outlined),label:'Plans'),
        ]),
    );
  }
  Widget _loginPage()=>Scaffold(
    backgroundColor:_adminCream,appBar:AppBar(backgroundColor:_adminCream),
    body:SafeArea(child:Center(child:SingleChildScrollView(
      padding:const EdgeInsets.all(24),
      child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:420),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          const Icon(Icons.admin_panel_settings_outlined,color:_adminOrange,size:68),
          const SizedBox(height:18),
          const Text('Company administration',textAlign:TextAlign.center,
            style:TextStyle(color:_adminInk,fontSize:26,fontWeight:FontWeight.w900)),
          const SizedBox(height:7),
          const Text('Internal NOOK portal. Only pre-authorised admin accounts can sign in.',
            textAlign:TextAlign.center,style:TextStyle(color:_adminMuted,fontSize:12,height:1.5)),
          const SizedBox(height:28),
          TextField(controller:_email,keyboardType:TextInputType.emailAddress,
            decoration:const InputDecoration(labelText:'Admin email',prefixIcon:Icon(Icons.email_outlined),
              filled:true,fillColor:Colors.white)),
          const SizedBox(height:12),
          TextField(controller:_password,obscureText:!_visible,
            decoration:InputDecoration(labelText:'Password',prefixIcon:const Icon(Icons.lock_outline),
              filled:true,fillColor:Colors.white,
              suffixIcon:IconButton(onPressed:()=>setState(()=>_visible=!_visible),
                icon:Icon(_visible?Icons.visibility:Icons.visibility_off)))),
          if(_error!=null)Padding(padding:const EdgeInsets.only(top:12),
            child:Text(_error!,style:const TextStyle(color:Colors.red,fontSize:12))),
          const SizedBox(height:20),
          SizedBox(height:52,child:FilledButton(
            style:FilledButton.styleFrom(backgroundColor:_adminOrange),
            onPressed:_loading?null:_login,
            child:Text(_loading?'Signing in…':'Admin sign in'))),
          const SizedBox(height:14),
          const Text('Admin role is assigned internally; public signup cannot create admin access.',
            textAlign:TextAlign.center,style:TextStyle(color:_adminMuted,fontSize:10)),
        ]),
      ),
    ))),
  );
  Widget _overview()=>ListView(padding:const EdgeInsets.all(18),children:[
    const Text('Operations overview',style:TextStyle(color:_adminInk,fontSize:22,fontWeight:FontWeight.w900)),
    const SizedBox(height:5),const Text('Live NOOK platform counts.',style:TextStyle(color:_adminMuted,fontSize:12)),
    const SizedBox(height:16),
    Wrap(spacing:10,runSpacing:10,children:[
      _metric('Users','users',Icons.people_outline),
      _metric('Properties','properties',Icons.apartment_outlined),
      _metric('Pending listings','pending_listings',Icons.pending_actions),
      _metric('Pending providers','pending_providers',Icons.verified_user_outlined),
      _metric('Service bookings','service_bookings',Icons.handyman_outlined),
      _metric('Join requests','pending_join_requests',Icons.person_add_alt_1),
    ]),
    const SizedBox(height:20),
    _jump('Review property listings',_metrics['pending_listings']??0,Icons.apartment_outlined,1),
    _jump('Verify service providers',_metrics['pending_providers']??0,Icons.verified_outlined,2),
  ]);
  Widget _metric(String title,String key,IconData icon)=>SizedBox(width:(MediaQuery.sizeOf(context).width-46)/2,
    child:Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(
      color:Colors.white,borderRadius:BorderRadius.circular(17),border:Border.all(color:_adminLine)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(icon,color:_adminOrange),const SizedBox(height:9),
        Text('${_metrics[key]??0}',style:const TextStyle(color:_adminInk,fontSize:25,fontWeight:FontWeight.w900)),
        Text(title,style:const TextStyle(color:_adminMuted,fontSize:11)),
      ])));
  Widget _jump(String title,dynamic count,IconData icon,int tab)=>Card(
    color:Colors.white,child:ListTile(onTap:()=>setState(()=>_tab=tab),
      leading:Icon(icon,color:_adminOrange),title:Text(title,style:const TextStyle(fontWeight:FontWeight.w800)),
      trailing:Text('$count',style:const TextStyle(color:_adminOrange,fontWeight:FontWeight.w900))));
  Widget _listingQueue()=>ListView(padding:const EdgeInsets.all(16),children:[
    const Text('Property review queue',style:TextStyle(color:_adminInk,fontSize:20,fontWeight:FontWeight.w900)),
    const SizedBox(height:10),
    ..._properties.map((p)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(13),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Expanded(child:Text(p['name']?.toString()??'Property',
          style:const TextStyle(color:_adminInk,fontWeight:FontWeight.w900))),
          _pill(p['status']?.toString()??'draft')]),
        Text('${p["mode"]} • ${p["category"]} • Owner ${p["owner_id"]}',style:const TextStyle(color:_adminMuted,fontSize:10)),
        if(p['status']=='pending_review')Row(children:[
          TextButton(onPressed:()=>_moderateListing(p,'rejected'),child:const Text('Reject')),
          const Spacer(),FilledButton(style:FilledButton.styleFrom(backgroundColor:_adminOrange),
            onPressed:()=>_moderateListing(p,'published'),child:const Text('Publish')),
        ]),
        if(p['status']=='published')Align(alignment:Alignment.centerRight,
          child:TextButton(onPressed:()=>_moderateListing(p,'suspended'),child:const Text('Suspend'))),
      ])))),
    if(_properties.isEmpty)const Text('No listing records yet.',style:TextStyle(color:_adminMuted)),
  ]);
  Widget _providerQueue()=>ListView(padding:const EdgeInsets.all(16),children:[
    const Text('Service provider verification',style:TextStyle(color:_adminInk,fontSize:20,fontWeight:FontWeight.w900)),
    const SizedBox(height:10),
    ..._providers.map((p)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(13),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Expanded(child:Text(p['business_name']?.toString()??'Provider',
          style:const TextStyle(color:_adminInk,fontWeight:FontWeight.w900))),
          _pill(p['verification_status']?.toString()??'pending')]),
        Text('${p["city"]} • ${p["phone"]}',style:const TextStyle(color:_adminMuted,fontSize:11)),
        if(p['verification_status']=='pending')Row(children:[
          TextButton(onPressed:()=>_moderateProvider(p,'rejected'),child:const Text('Reject')),
          const Spacer(),FilledButton(style:FilledButton.styleFrom(backgroundColor:_adminOrange),
            onPressed:()=>_moderateProvider(p,'verified'),child:const Text('Verify')),
        ]),
        if(p['verification_status']=='verified')Align(alignment:Alignment.centerRight,
          child:TextButton(onPressed:()=>_moderateProvider(p,'suspended'),child:const Text('Suspend'))),
      ])))),
    if(_providers.isEmpty)const Text('No provider records yet.',style:TextStyle(color:_adminMuted)),
  ]);
  Widget _usersPage()=>ListView(padding:const EdgeInsets.all(16),children:[
    const Text('Platform users',style:TextStyle(color:_adminInk,fontSize:20,fontWeight:FontWeight.w900)),
    const SizedBox(height:10),
    ..._users.map((u)=>Card(color:Colors.white,child:ListTile(
      title:Text(u['display_name']?.toString()??'User',style:const TextStyle(fontWeight:FontWeight.w800)),
      subtitle:Text('${u["email"]??""} • ${u["phone"]??""} • ${u["workspace_type"]??""}',
        style:const TextStyle(color:_adminMuted,fontSize:10)),
    ))),
  ]);
  Widget _bookingsPage()=>ListView(padding:const EdgeInsets.all(16),children:[
    const Text('Service bookings',style:TextStyle(color:_adminInk,fontSize:20,fontWeight:FontWeight.w900)),
    const SizedBox(height:10),
    ..._bookings.map((b)=>Card(color:Colors.white,child:ListTile(
      title:Text(b['issue_detail']?.toString()??'Service request',
        style:const TextStyle(fontWeight:FontWeight.w800)),
      subtitle:Text('${b["status"]} • ${b["service_address"]}',
        style:const TextStyle(color:_adminMuted,fontSize:11)),
    ))),
  ]);
  Widget _pill(String value)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
    decoration:BoxDecoration(color:_adminOrange.withValues(alpha:.12),borderRadius:BorderRadius.circular(20)),
    child:Text(value.toUpperCase(),style:const TextStyle(color:_adminOrange,fontSize:9,fontWeight:FontWeight.w900)));
}
