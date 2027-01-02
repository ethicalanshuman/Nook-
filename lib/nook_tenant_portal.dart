import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'nook_wordmark.dart';

const _tOrange=Color(0xFFF07832),_tCream=Color(0xFFFFF8EF),_tInk=Color(0xFF292521),_tMuted=Color(0xFF81766C),_tLine=Color(0xFFE8DFD3);

class NookTenantPortalScreen extends StatefulWidget {
 const NookTenantPortalScreen({super.key});
 @override State<NookTenantPortalScreen> createState()=>_NookTenantPortalScreenState();
}
class _NookTenantPortalScreenState extends State<NookTenantPortalScreen> {
 int _tab=0; bool _loading=true; String? _error;
 List<Map<String,dynamic>> _members=[],_bills=[],_payments=[],_issues=[],_requests=[],_agreements=[];
 @override void initState(){super.initState();_load();}
 Future<void> _load() async {
  if(mounted)setState(()=>_loading=true);
  try {
   final db=Supabase.instance.client,user=db.auth.currentUser;
   if(user==null)throw Exception('Please sign in again.');
   final rawMembers=await db.from('memberships')
    .select('id,property_id,unit_id,status,rent_amount,security_deposit,start_date,properties(name,address,mode),units(label)')
    .eq('user_id',user.id).order('created_at',ascending:false);
   final members=(rawMembers as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   final ids=members.map((m)=>m['id'].toString()).toList();
   final rawBills=ids.isEmpty?[]:await db.from('bills')
    .select('id,membership_id,period_start,period_end,rent_amount,utility_amount,fees_amount,credits_amount,total_amount,status,due_date,created_at')
    .inFilter('membership_id',ids).order('created_at',ascending:false);
   final bills=(rawBills as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   final billIds=bills.map((b)=>b['id'].toString()).toList();
   final rawPayments=billIds.isEmpty?[]:await db.from('payment_submissions')
    .select('id,bill_id,amount,method,reference,status,proof_url,payer_note,created_at,reviewed_at')
    .inFilter('bill_id',billIds).order('created_at',ascending:false);
   final propertyIds=members.map((m)=>m['property_id'].toString()).toSet().toList();
   final rawIssues=propertyIds.isEmpty?[]:await db.from('maintenance_requests')
    .select('id,property_id,title,description,status,priority,created_at')
    .inFilter('property_id',propertyIds).order('created_at',ascending:false);
   final rawAgreements=await db.from('rental_agreements')
    .select('id,property_id,agreement_number,start_date,end_date,monthly_rent,security_deposit,terms,status,owner_signed_at,tenant_accepted_at,document_url,created_at')
    .eq('tenant_id',user.id).order('created_at',ascending:false);
   final rawRequests=await db.from('property_join_requests')
    .select('id,property_id,status,requested_message,created_at')
    .eq('tenant_id',user.id).order('created_at',ascending:false);
   if(mounted)setState((){
    _members=members;_bills=bills;
    _payments=(rawPayments as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _issues=(rawIssues as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _requests=(rawRequests as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _agreements=(rawAgreements as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _loading=false;_error=null;
   });
  } on PostgrestException catch(e) {
   if(mounted)setState((){_loading=false;_error=e.message;});
  } catch(e) {
   if(mounted)setState((){_loading=false;_error=e.toString().replaceFirst('Exception: ','');});
  }
 }
 double _paid(String billId)=>_payments.where((p)=>p['bill_id'].toString()==billId&&p['status']=='verified')
  .fold<double>(0,(sum,p)=>sum+(p['amount'] as num).toDouble());
 double _due(Map<String,dynamic> b){
  final total=(b['total_amount'] as num).toDouble();
  return (total-_paid(b['id'].toString())).clamp(0,total).toDouble();
 }
 String _propertyName(Map<String,dynamic> m)=>(m['properties'] as Map?)?['name']?.toString()??'Property';
 String _unitName(Map<String,dynamic> m)=>(m['units'] as Map?)?['label']?.toString()??'Unit';
 void _toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Widget _field(TextEditingController c,String label,{bool numeric=false,int lines=1})=>Padding(
  padding:const EdgeInsets.only(bottom:10),child:TextFormField(controller:c,maxLines:lines,
   keyboardType:numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
   validator:(v){
    if(numeric){final n=double.tryParse(v??'');return n==null||n<=0?'Enter an amount greater than zero':null;}
    return lines>1&&(v??'').trim().length<5?'Please enter at least five characters':null;
   },
   decoration:InputDecoration(labelText:label,border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))),
  ));
 Future<void> _submitPayment(Map<String,dynamic> bill) async {
  final amount=TextEditingController(text:_due(bill).toStringAsFixed(2));
  final ref=TextEditingController(),proof=TextEditingController(),note=TextEditingController();
  String method='upi';final key=GlobalKey<FormState>();
  final result=await showDialog<Map<String,String>>(context:context,builder:(c)=>StatefulBuilder(
   builder:(c,refresh)=>AlertDialog(
    title:const Text('Submit payment evidence'),
    content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
     Text('Outstanding: Rs. '+_due(bill).toStringAsFixed(2),style:const TextStyle(color:_tMuted,fontSize:12)),
     _field(amount,'Amount paid (Rs.)',numeric:true),
     DropdownButtonFormField<String>(value:method,decoration:const InputDecoration(labelText:'Payment method'),
      items:const [DropdownMenuItem(value:'upi',child:Text('UPI')),
       DropdownMenuItem(value:'bank_transfer',child:Text('Bank transfer')),
       DropdownMenuItem(value:'cash',child:Text('Cash')),
       DropdownMenuItem(value:'other',child:Text('Other'))],
      onChanged:(v){if(v!=null)refresh(()=>method=v);}),
     _field(ref,'Transaction / receipt reference'),
     _field(proof,'Screenshot link (optional)'),
     _field(note,'Note for owner'),
    ]))),
    actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
     FilledButton(style:FilledButton.styleFrom(backgroundColor:_tOrange),onPressed:(){
      if(key.currentState!.validate())Navigator.pop(c,{'amount':amount.text.trim(),'method':method,'ref':ref.text.trim(),'proof':proof.text.trim(),'note':note.text.trim()});
     },child:const Text('Submit for verification'))],
   ),
  ));
  amount.dispose();ref.dispose();proof.dispose();note.dispose();if(result==null)return;
  final value=double.tryParse(result['amount']??'')??-1,proofUrl=result['proof']??'';
  if(value<=0){_toast('Enter a valid amount.');return;}
  if(proofUrl.isNotEmpty&&(!proofUrl.startsWith('https://')||Uri.tryParse(proofUrl)==null)){_toast('Use a valid HTTPS screenshot link.');return;}
  try {
   await Supabase.instance.client.rpc('nook_submit_payment_evidence',params:{
    'p_bill_id':bill['id'],'p_tenant_id':Supabase.instance.client.auth.currentUser!.id,
    'p_amount':value,'p_method':result['method'],'p_reference':result['ref'],
    'p_proof_url':proofUrl,'p_payer_note':result['note'],
   });
   _toast('Payment evidence sent. It remains pending until the owner verifies it.');
   await _load();
  } on PostgrestException catch(e){_toast(e.message);} catch(_){_toast('Payment evidence could not be submitted.');}
 }
 Future<void> _joinProperty() async {
  final code=TextEditingController();
  final result=await showDialog<String>(context:context,builder:(c)=>AlertDialog(
   title:const Text('Join a property'),
   content:TextField(controller:code,textCapitalization:TextCapitalization.characters,
    maxLength:10,decoration:const InputDecoration(labelText:'10-character building code')),
   actions:[
    TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
    FilledButton(style:FilledButton.styleFrom(backgroundColor:_tOrange),
     onPressed:()=>Navigator.pop(c,code.text.trim().toUpperCase()),child:const Text('Send request')),
   ],
  ));
  code.dispose();if(result==null||result.isEmpty)return;
  try{
   final response=await Supabase.instance.client.functions.invoke('nook-property-access',body:{
    'action':'join_property','building_code':result,
   });
   if(response.status<200||response.status>=300){
    final data=response.data;
    throw Exception(data is Map?data['error']?.toString():'Join request failed');
   }
   _toast('Joining request sent. Your owner must approve it before your tenancy becomes active.');
   await _load();
  }on FunctionException catch(e){_toast(e.details.toString());}
  catch(e){_toast(e.toString().replaceFirst('Exception: ',''));}
 }
 Future<void> _newIssue() async {
  final active=_members.where((m)=>m['status']=='active').toList();
  if(active.isEmpty){_toast('An active membership is required to report an issue.');return;}
  String memberId=active.first['id'].toString();
  final title=TextEditingController(),desc=TextEditingController();String priority='normal';
  final key=GlobalKey<FormState>();
  final result=await showDialog<List<String>>(context:context,builder:(c)=>StatefulBuilder(
   builder:(c,refresh)=>AlertDialog(
    title:const Text('New maintenance request'),
    content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
     DropdownButtonFormField<String>(value:memberId,decoration:const InputDecoration(labelText:'Property / unit'),
      items:active.map((m)=>DropdownMenuItem(value:m['id'].toString(),child:Text(_propertyName(m)+' • '+_unitName(m)))).toList(),
      onChanged:(v){if(v!=null)refresh(()=>memberId=v);}),
     _field(title,'Issue title'),_field(desc,'Describe the issue',lines:4),
     DropdownButtonFormField<String>(value:priority,decoration:const InputDecoration(labelText:'Priority'),
      items:const [DropdownMenuItem(value:'low',child:Text('Low')),DropdownMenuItem(value:'normal',child:Text('Normal')),DropdownMenuItem(value:'high',child:Text('High'))],
      onChanged:(v){if(v!=null)refresh(()=>priority=v);}),
    ]))),
    actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
     FilledButton(style:FilledButton.styleFrom(backgroundColor:_tOrange),onPressed:(){
      if(key.currentState!.validate())Navigator.pop(c,[memberId,title.text.trim(),desc.text.trim(),priority]);
     },child:const Text('Submit'))],
   ),
  ));
  title.dispose();desc.dispose();if(result==null)return;
  final member=active.firstWhere((m)=>m['id'].toString()==result[0]);
  try {
   await Supabase.instance.client.from('maintenance_requests').insert({
    'property_id':member['property_id'],'raised_by':Supabase.instance.client.auth.currentUser!.id,
    'title':result[1],'description':result[2],'priority':result[3],'status':'open',
   });
   _toast('Maintenance request submitted.');await _load();
  } on PostgrestException catch(e){_toast(e.message);} catch(_){_toast('Request could not be submitted.');}
 }
 @override Widget build(BuildContext context)=>Scaffold(
  backgroundColor:_tCream,
  appBar:AppBar(backgroundColor:_tCream,title:const SizedBox(width:140,height:42,child:CustomPaint(painter:NookWordmarkPainter())),
   actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh_rounded))]),
  body:_loading?const Center(child:CircularProgressIndicator(color:_tOrange)):
   _error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
    Text(_error!,textAlign:TextAlign.center,style:const TextStyle(color:_tMuted)),
    TextButton(onPressed:_load,child:const Text('Retry')),
   ])):IndexedStack(index:_tab,children:[_home(),_billsPage(),_agreementsPage(),_issuesPage(),_profilePage()]),
  bottomNavigationBar:NavigationBar(backgroundColor:Colors.white,selectedIndex:_tab,
   onDestinationSelected:(v)=>setState(()=>_tab=v),destinations:const [
    NavigationDestination(icon:Icon(Icons.home_outlined),label:'Home'),
    NavigationDestination(icon:Icon(Icons.receipt_long_outlined),label:'Bills'),
    NavigationDestination(icon:Icon(Icons.description_outlined),label:'Agreements'),
    NavigationDestination(icon:Icon(Icons.handyman_outlined),label:'Complaints'),
    NavigationDestination(icon:Icon(Icons.person_outline),label:'Profile'),
   ]),
 );
 Widget _home()=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
  Container(padding:const EdgeInsets.all(19),decoration:BoxDecoration(color:_tInk,borderRadius:BorderRadius.circular(20)),
   child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    const Text('YOUR SPACE, IN ONE PLACE',style:TextStyle(color:Color(0xFFFFC49E),fontSize:10,letterSpacing:1.3,fontWeight:FontWeight.w900)),
    const SizedBox(height:8),Text(Supabase.instance.client.auth.currentUser?.userMetadata?['display_name']?.toString()??'Welcome to NOOK',
     style:const TextStyle(color:Colors.white,fontSize:21,fontWeight:FontWeight.w900)),
    const SizedBox(height:4),const Text('Your rent, payments and property updates.',style:TextStyle(color:Color(0xFFE8DFD3),fontSize:11)),
   ])),
  const SizedBox(height:14),
  SizedBox(width:double.infinity,child:OutlinedButton.icon(
   onPressed:_joinProperty,icon:const Icon(Icons.key_outlined,color:_tOrange),
   label:const Text('Join another property with code'))),
  if(_members.where((m)=>m['status']=='active').isEmpty)
   _empty('No active property yet','Join using the secure code shared by your owner, then wait for approval.'),
  ..._members.where((m)=>m['status']=='active').map((m){
   final p=Map<String,dynamic>.from(m['properties'] as Map? ?? {});
   final a=Map<String,dynamic>.from(p['address'] as Map? ?? {});
   return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Text(p['name']?.toString()??'My property',style:const TextStyle(color:_tInk,fontWeight:FontWeight.w900,fontSize:16)),
    Text((a['line1']??'').toString()+', '+(a['city']??'').toString(),style:const TextStyle(color:_tMuted,fontSize:11)),
    const SizedBox(height:7),Text('Unit: '+_unitName(m)+' • Rent Rs. '+(m['rent_amount'] as num).toStringAsFixed(0)+' / month',style:const TextStyle(color:_tInk,fontSize:12)),
   ])));
  }),
  const SizedBox(height:10),
  Row(children:[Expanded(child:_metric('Bills',_bills.length.toString(),Icons.receipt_long_outlined)),
   const SizedBox(width:8),Expanded(child:_metric('Open payments',_bills.where((b)=>_due(b)>0).length.toString(),Icons.pending_actions))]),
  if(_requests.isNotEmpty)...[
   const SizedBox(height:14),const Text('Your joining requests',style:TextStyle(color:_tInk,fontWeight:FontWeight.w900)),
   ..._requests.map((r)=>ListTile(contentPadding:EdgeInsets.zero,
    title:Text(r['status'].toString().toUpperCase(),style:const TextStyle(color:_tInk,fontWeight:FontWeight.w800)),
    subtitle:Text('Request date: '+r['created_at'].toString(),style:const TextStyle(color:_tMuted,fontSize:10)),
    trailing:const Icon(Icons.hourglass_bottom,color:_tOrange))),
  ],
 ]));
 Widget _billsPage()=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
  const Text('My bills',style:TextStyle(color:_tInk,fontSize:21,fontWeight:FontWeight.w900)),
  const SizedBox(height:10),
  if(_bills.isEmpty)_empty('No bills available','Bills created by your owner will appear here.'),
  ..._bills.map((b){
   final total=(b['total_amount'] as num).toDouble(),paid=_paid(b['id'].toString()),due=_due(b);
   final pending=_payments.any((p)=>p['bill_id'].toString()==b['id'].toString()&&p['status']=='pending');
   return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text(b['period_start'].toString()+' – '+b['period_end'].toString(),style:const TextStyle(color:_tInk,fontWeight:FontWeight.w900))),_pill(b['status'].toString())]),
    const SizedBox(height:7),
    Text('Rent Rs. '+(b['rent_amount'] as num).toStringAsFixed(0)+' • Electricity Rs. '+(b['utility_amount'] as num).toStringAsFixed(0)+' • Other Rs. '+(b['fees_amount'] as num).toStringAsFixed(0),
     style:const TextStyle(color:_tMuted,fontSize:10)),
    const SizedBox(height:7),
    Row(children:[Expanded(child:Text('Total Rs. '+total.toStringAsFixed(2)+' • Paid Rs. '+paid.toStringAsFixed(2),style:const TextStyle(color:_tInk,fontSize:11))),
     Text('Due Rs. '+due.toStringAsFixed(2),style:const TextStyle(color:_tOrange,fontWeight:FontWeight.w900))]),
    if(due>0)Align(alignment:Alignment.centerRight,child:FilledButton(
     onPressed:pending?null:()=>_submitPayment(b),style:FilledButton.styleFrom(backgroundColor:_tOrange),
     child:Text(pending?'Verification pending':'Submit payment evidence'))),
    if(pending)const Text('Your previous payment evidence is awaiting owner review.',style:TextStyle(color:_tMuted,fontSize:10)),
   ])));
  }),
 ]));
 Widget _agreementsPage()=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
  const Text('Rental agreements',style:TextStyle(color:_tInk,fontSize:21,fontWeight:FontWeight.w900)),
  const SizedBox(height:10),
  if(_agreements.isEmpty)_empty('No agreements yet','Your owner will send an agreement here for review.'),
  ..._agreements.map((a)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),child:Column(
   crossAxisAlignment:CrossAxisAlignment.start,children:[
    Row(children:[Expanded(child:Text(a['agreement_number'].toString(),style:const TextStyle(color:_tInk,fontWeight:FontWeight.w900))),_pill(a['status'].toString())]),
    Text('Rent Rs. '+(a['monthly_rent'] as num).toStringAsFixed(0)+' • Deposit Rs. '+(a['security_deposit'] as num).toStringAsFixed(0),
     style:const TextStyle(color:_tMuted,fontSize:11)),
    Text(a['start_date'].toString()+' to '+(a['end_date']??'Open-ended').toString(),
     style:const TextStyle(color:_tMuted,fontSize:10)),
    if((a['terms']??'').toString().isNotEmpty)...[
     const SizedBox(height:8),Text('Terms',style:const TextStyle(color:_tInk,fontWeight:FontWeight.w800,fontSize:11)),
     Text(a['terms'].toString(),style:const TextStyle(color:_tMuted,fontSize:11,height:1.4)),
    ],
    if(a['status']=='pending_tenant')Align(alignment:Alignment.centerRight,child:FilledButton(
     style:FilledButton.styleFrom(backgroundColor:_tOrange),
     onPressed:()=>_acceptAgreement(a),child:const Text('I have reviewed and accept'))),
    if(a['status']=='active')const Text('Accepted in NOOK. This is an in-app acknowledgement, not a certified digital signature.',
     style:TextStyle(color:_tMuted,fontSize:10)),
   ],
  )))),
 ]));
 Future<void> _acceptAgreement(Map<String,dynamic> agreement)async{
  final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
   title:const Text('Accept rental agreement?'),
   content:const Text('Confirm that you have read the displayed terms and agree to record your acceptance in NOOK. This does not replace any legally required signed document.'),
   actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Review again')),
    FilledButton(style:FilledButton.styleFrom(backgroundColor:_tOrange),
     onPressed:()=>Navigator.pop(c,true),child:const Text('Confirm acceptance'))],
  ));
  if(yes!=true)return;
  try{
   await Supabase.instance.client.rpc('nook_accept_rental_agreement',params:{
    'p_agreement_id':agreement['id'],
    'p_tenant_id':Supabase.instance.client.auth.currentUser!.id,
   });
   _toast('Agreement acceptance recorded.');await _load();
  }on PostgrestException catch(e){_toast(e.message);}
  catch(_){_toast('Agreement acceptance could not be recorded.');}
 }
 Widget _issuesPage()=>RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
  Row(children:[const Expanded(child:Text('Complaints & maintenance',style:TextStyle(color:_tInk,fontSize:20,fontWeight:FontWeight.w900))),
   FilledButton.icon(onPressed:_newIssue,style:FilledButton.styleFrom(backgroundColor:_tOrange),icon:const Icon(Icons.add,size:16),label:const Text('New'))]),
  const SizedBox(height:10),
  if(_issues.isEmpty)_empty('No maintenance requests','Report a repair, cleaning or maintenance issue.'),
  ..._issues.map((x)=>Card(color:Colors.white,child:ListTile(
   leading:const Icon(Icons.handyman_outlined,color:_tOrange),
   title:Text(x['title'].toString(),style:const TextStyle(color:_tInk,fontWeight:FontWeight.w800)),
   subtitle:Text(x['description'].toString()+' • '+x['created_at'].toString(),style:const TextStyle(color:_tMuted,fontSize:10)),
   trailing:_pill(x['status'].toString()),
  ))),
 ]));
 Widget _profilePage()=>ListView(padding:const EdgeInsets.all(16),children:[
  const Text('My profile',style:TextStyle(color:_tInk,fontSize:21,fontWeight:FontWeight.w900)),
  ListTile(leading:const Icon(Icons.person_outline,color:_tOrange),
   title:Text(Supabase.instance.client.auth.currentUser?.userMetadata?['display_name']?.toString()??'Tenant'),
   subtitle:Text(Supabase.instance.client.auth.currentUser?.email??'',style:const TextStyle(color:_tMuted,fontSize:11))),
  ListTile(leading:const Icon(Icons.phone_outlined,color:_tOrange),
   title:Text(Supabase.instance.client.auth.currentUser?.phone??'Phone verification is not enabled yet')),
  const ListTile(leading:Icon(Icons.security_outlined,color:_tOrange),
   title:Text('Payment proof is reviewed by your property owner. No automatic charge is made by NOOK.')),
  const Divider(),
  ListTile(
   leading:const Icon(Icons.logout_rounded,color:Colors.red),
   title:const Text('Sign out'),
   onTap:()async{
    await Supabase.instance.client.auth.signOut();
    if(mounted)Navigator.of(context).popUntil((route)=>route.isFirst);
   },
  ),
 ]);
 Widget _metric(String label,String value,IconData icon)=>Container(padding:const EdgeInsets.all(13),
  decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:_tLine)),
  child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Icon(icon,color:_tOrange),const SizedBox(height:6),
   Text(value,style:const TextStyle(color:_tInk,fontSize:20,fontWeight:FontWeight.w900)),
   Text(label,style:const TextStyle(color:_tMuted,fontSize:10)),
  ]));
 Widget _pill(String value)=>Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),
  decoration:BoxDecoration(color:_tOrange.withValues(alpha:.12),borderRadius:BorderRadius.circular(18)),
  child:Text(value.toUpperCase(),style:const TextStyle(color:_tOrange,fontSize:9,fontWeight:FontWeight.w900)));
 Widget _empty(String title,String subtitle)=>Container(padding:const EdgeInsets.all(20),
  decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),
  child:Column(children:[const Icon(Icons.home_work_outlined,color:_tOrange,size:34),const SizedBox(height:8),
   Text(title,style:const TextStyle(color:_tInk,fontWeight:FontWeight.w900)),const SizedBox(height:4),
   Text(subtitle,textAlign:TextAlign.center,style:const TextStyle(color:_tMuted,fontSize:11))]));
}
