import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _ro=Color(0xFFF07832),_rc=Color(0xFFFFF8EF),_ri=Color(0xFF292521),_rm=Color(0xFF81766C),_rl=Color(0xFFE8DFD3);

class NookResidentialOperationsScreen extends StatefulWidget{
 final String initialSection;
 const NookResidentialOperationsScreen({super.key,this.initialSection='Agreements'});
 @override State<NookResidentialOperationsScreen> createState()=>_NookResidentialOperationsScreenState();
}
class _NookResidentialOperationsScreenState extends State<NookResidentialOperationsScreen>{
 late String _section=widget.initialSection;
 bool _loading=true;String? _error;
 List<Map<String,dynamic>> _members=[],_agreements=[],_deposits=[],_expenses=[],_notifications=[];
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{
  if(mounted)setState(()=>_loading=true);
  try{
   final db=Supabase.instance.client,user=db.auth.currentUser;
   if(user==null)throw Exception('Sign in to continue.');
   final propertyRows=await db.from('properties').select('id').eq('owner_id',user.id);
   final ids=(propertyRows as List).map((x)=>(x as Map)['id'].toString()).toList();
   final rawMembers=ids.isEmpty?[]:await db.from('memberships')
    .select('id,property_id,user_id,status,rent_amount,security_deposit,profiles(display_name,email),properties(name),units(label)')
    .inFilter('property_id',ids).eq('status','active').order('created_at',ascending:false);
   final rawAgreements=ids.isEmpty?[]:await db.from('rental_agreements')
    .select('id,membership_id,property_id,tenant_id,agreement_number,start_date,end_date,monthly_rent,security_deposit,status,terms')
    .inFilter('property_id',ids).order('created_at',ascending:false);
   final rawDeposits=ids.isEmpty?[]:await db.from('deposit_transactions')
    .select('id,membership_id,transaction_type,amount,payment_method,reference,note,recorded_at')
    .inFilter('property_id',ids).order('recorded_at',ascending:false);
   final rawExpenses=ids.isEmpty?[]:await db.from('property_expenses')
    .select('id,category,description,amount,expense_date,vendor,receipt_url')
    .inFilter('property_id',ids).order('expense_date',ascending:false);
   final rawNotifications=await db.from('user_notifications')
    .select('id,title,body,category,read_at,created_at')
    .eq('user_id',user.id).order('created_at',ascending:false).limit(100);
   if(mounted)setState((){
    _members=(rawMembers as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _agreements=(rawAgreements as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _deposits=(rawDeposits as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _expenses=(rawExpenses as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _notifications=(rawNotifications as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    _loading=false;_error=null;
   });
  }on PostgrestException catch(e){if(mounted)setState((){_loading=false;_error=e.message;});}
  catch(e){if(mounted)setState((){_loading=false;_error=e.toString().replaceFirst('Exception: ','');});}
 }
 void _toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Map<String,dynamic> _profile(Map<String,dynamic> m)=>Map<String,dynamic>.from(m['profiles'] as Map? ?? {});
 Map<String,dynamic> _property(Map<String,dynamic> m)=>Map<String,dynamic>.from(m['properties'] as Map? ?? {});
 Map<String,dynamic> _unit(Map<String,dynamic> m)=>Map<String,dynamic>.from(m['units'] as Map? ?? {});
 Widget _field(TextEditingController c,String label,{bool numeric=false,int lines=1})=>Padding(
  padding:const EdgeInsets.only(bottom:10),child:TextFormField(controller:c,maxLines:lines,
   keyboardType:numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
   validator:(v){if(numeric){final n=double.tryParse(v??'');return n==null||n<0?'Enter a valid non-negative amount':null;}return (v??'').trim().isEmpty?'Required':null;},
   decoration:InputDecoration(labelText:label,border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)))));
 Future<void> _createAgreement()async{
  if(_members.isEmpty){_toast('An active tenant membership is required.');return;}
  String memberId=_members.first['id'].toString();
  final number=TextEditingController(text:'NOK-'+DateTime.now().millisecondsSinceEpoch.toString());
  final rent=TextEditingController(text:(_members.first['rent_amount']??0).toString());
  final deposit=TextEditingController(text:(_members.first['security_deposit']??0).toString());
  final terms=TextEditingController();DateTime start=DateTime.now(),end=DateTime.now().add(const Duration(days:365));
  final key=GlobalKey<FormState>();
  final ok=await showDialog<bool>(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
   title:const Text('Create rental agreement'),
   content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    DropdownButtonFormField<String>(value:memberId,isExpanded:true,decoration:const InputDecoration(labelText:'Tenant / unit'),
     items:_members.map((m)=>DropdownMenuItem(value:m['id'].toString(),child:Text(
      '${_profile(m)['display_name']??'Tenant'} • ${_property(m)['name']??'Property'} / ${_unit(m)['label']??'Unit'}'))).toList(),
     onChanged:(v){if(v!=null)refresh((){memberId=v;final m=_members.firstWhere((x)=>x['id'].toString()==v);rent.text=(m['rent_amount']??0).toString();deposit.text=(m['security_deposit']??0).toString();});}),
    _field(number,'Agreement number'),_field(rent,'Monthly rent (₹)',numeric:true),_field(deposit,'Security deposit (₹)',numeric:true),
    ListTile(contentPadding:EdgeInsets.zero,title:Text('Start: '+start.toIso8601String().substring(0,10)),
     trailing:TextButton(onPressed:()async{final d=await showDatePicker(context:context,firstDate:DateTime(2000),lastDate:DateTime.now().add(const Duration(days:3650)),initialDate:start);if(d!=null)refresh(()=>start=d);},child:const Text('Change'))),
    ListTile(contentPadding:EdgeInsets.zero,title:Text('End: '+end.toIso8601String().substring(0,10)),
     trailing:TextButton(onPressed:()async{final d=await showDatePicker(context:context,firstDate:start,lastDate:DateTime.now().add(const Duration(days:3650)),initialDate:end);if(d!=null)refresh(()=>end=d);},child:const Text('Change'))),
    _field(terms,'Terms and conditions',lines:4),
   ]))),
   actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
    FilledButton(style:FilledButton.styleFrom(backgroundColor:_ro),onPressed:(){if(key.currentState!.validate()&&end.isAfter(start))Navigator.pop(c,true);},child:const Text('Create draft'))],
  )));
  if(ok!=true){number.dispose();rent.dispose();deposit.dispose();terms.dispose();return;}
  final m=_members.firstWhere((x)=>x['id'].toString()==memberId);
  try{
   await Supabase.instance.client.from('rental_agreements').insert({
    'membership_id':memberId,'property_id':m['property_id'],
    'owner_id':Supabase.instance.client.auth.currentUser!.id,'tenant_id':m['user_id'],
    'agreement_number':number.text.trim(),'start_date':start.toIso8601String().substring(0,10),
    'end_date':end.toIso8601String().substring(0,10),
    'monthly_rent':double.parse(rent.text.trim()),'security_deposit':double.parse(deposit.text.trim()),
    'terms':terms.text.trim(),'status':'draft',
   });
   _toast('Agreement draft saved.');await _load();
  }on PostgrestException catch(e){_toast(e.message);}catch(_){_toast('Agreement could not be saved.');}
  number.dispose();rent.dispose();deposit.dispose();terms.dispose();
 }
 Future<void> _sendAgreement(Map<String,dynamic> agreement)async{
  final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
   title:const Text('Send agreement to tenant?'),
   content:const Text('Tenant can review and accept this agreement in NOOK. This is not a certified digital signature.'),
   actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
    FilledButton(onPressed:()=>Navigator.pop(c,true),style:FilledButton.styleFrom(backgroundColor:_ro),child:const Text('Send'))]));
  if(yes!=true)return;
  try{await Supabase.instance.client.rpc('nook_send_rental_agreement',params:{
   'p_agreement_id':agreement['id'],'p_owner_id':Supabase.instance.client.auth.currentUser!.id});
   _toast('Agreement sent for tenant review.');await _load();
  }on PostgrestException catch(e){_toast(e.message);}catch(_){_toast('Agreement could not be sent.');}
 }
 Future<void> _recordDeposit()async{
  if(_members.isEmpty){_toast('No active tenants found.');return;}
  String memberId=_members.first['id'].toString(),type='collected',method='cash';
  final amount=TextEditingController(),reference=TextEditingController(),note=TextEditingController();
  final key=GlobalKey<FormState>();
  final result=await showDialog<List<String>>(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
   title:const Text('Record deposit transaction'),
   content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    DropdownButtonFormField<String>(value:memberId,isExpanded:true,decoration:const InputDecoration(labelText:'Tenant / unit'),
     items:_members.map((m)=>DropdownMenuItem(value:m['id'].toString(),child:Text(
      '${_profile(m)['display_name']??'Tenant'} • ${_unit(m)['label']??'Unit'}'))).toList(),
     onChanged:(v){if(v!=null)refresh(()=>memberId=v);}),
    DropdownButtonFormField<String>(value:type,decoration:const InputDecoration(labelText:'Type'),
     items:const [DropdownMenuItem(value:'collected',child:Text('Deposit collected')),
      DropdownMenuItem(value:'refunded',child:Text('Refund issued')),
      DropdownMenuItem(value:'adjustment',child:Text('Positive adjustment'))],
     onChanged:(v){if(v!=null)refresh(()=>type=v);}),
    _field(amount,'Amount (₹)',numeric:true),
    DropdownButtonFormField<String>(value:method,decoration:const InputDecoration(labelText:'Method'),
     items:const [DropdownMenuItem(value:'cash',child:Text('Cash')),DropdownMenuItem(value:'upi_manual',child:Text('UPI manual')),
      DropdownMenuItem(value:'bank_transfer',child:Text('Bank transfer')),DropdownMenuItem(value:'other_manual',child:Text('Other'))],
     onChanged:(v){if(v!=null)refresh(()=>method=v);}),
    _field(reference,'Reference (optional)'),_field(note,'Notes'),
   ]))),
   actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
    FilledButton(style:FilledButton.styleFrom(backgroundColor:_ro),onPressed:(){if(key.currentState!.validate())Navigator.pop(c,[memberId,type,amount.text.trim(),method,reference.text.trim(),note.text.trim()]);},child:const Text('Save'))])));
  amount.dispose();reference.dispose();note.dispose();if(result==null)return;
  try{await Supabase.instance.client.rpc('nook_record_deposit_transaction',params:{
   'p_membership_id':result[0],'p_owner_id':Supabase.instance.client.auth.currentUser!.id,
   'p_transaction_type':result[1],'p_amount':double.parse(result[2]),'p_payment_method':result[3],
   'p_reference':result[4],'p_note':result[5]});
   _toast(result[1]=='refunded'?'Refund recorded.':'Deposit recorded.');await _load();
  }on PostgrestException catch(e){_toast(e.message);}catch(_){_toast('Deposit could not be saved.');}
 }
 Future<void> _createExpense()async{
  final raw=await Supabase.instance.client.from('properties').select('id,name')
   .eq('owner_id',Supabase.instance.client.auth.currentUser!.id);
  final properties=(raw as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
  if(properties.isEmpty){_toast('Create a property first.');return;}
  String propertyId=properties.first['id'].toString(),category='maintenance';
  final desc=TextEditingController(),amount=TextEditingController(),vendor=TextEditingController(),receipt=TextEditingController();
  final key=GlobalKey<FormState>();
  final result=await showDialog<List<String>>(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
   title:const Text('Record property expense'),
   content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
    DropdownButtonFormField<String>(value:propertyId,decoration:const InputDecoration(labelText:'Property'),
     items:properties.map((p)=>DropdownMenuItem(value:p['id'].toString(),child:Text(p['name'].toString()))).toList(),
     onChanged:(v){if(v!=null)refresh(()=>propertyId=v);}),
    DropdownButtonFormField<String>(value:category,decoration:const InputDecoration(labelText:'Category'),
     items:const ['maintenance','utilities','staff','cleaning','supplies','tax','insurance','other'].map((v)=>DropdownMenuItem(value:v,child:Text(v))).toList(),
     onChanged:(v){if(v!=null)refresh(()=>category=v);}),
    _field(desc,'Description'),_field(amount,'Amount (₹)',numeric:true),_field(vendor,'Vendor'),_field(receipt,'Receipt HTTPS URL'),
   ]))),
   actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
    FilledButton(style:FilledButton.styleFrom(backgroundColor:_ro),onPressed:(){if(key.currentState!.validate())Navigator.pop(c,[propertyId,category,desc.text.trim(),amount.text.trim(),vendor.text.trim(),receipt.text.trim()]);},child:const Text('Save expense'))])));
  desc.dispose();amount.dispose();vendor.dispose();receipt.dispose();if(result==null)return;
  final value=double.tryParse(result[3])??-1,receiptUrl=result[5];
  if(value<=0){_toast('Enter a positive amount.');return;}
  if(receiptUrl.isNotEmpty&&(!receiptUrl.startsWith('https://')||Uri.tryParse(receiptUrl)==null)){_toast('Receipt link must be HTTPS.');return;}
  try{await Supabase.instance.client.from('property_expenses').insert({
   'property_id':result[0],'recorded_by':Supabase.instance.client.auth.currentUser!.id,
   'category':result[1],'description':result[2],'amount':value,'vendor':result[4],
   'receipt_url':receiptUrl.isEmpty?null:receiptUrl,
  });_toast('Expense saved.');await _load();
  }on PostgrestException catch(e){_toast(e.message);}catch(_){_toast('Expense could not be saved.');}
 }
 Future<void> _markRead(Map<String,dynamic> n)async{
  try{await Supabase.instance.client.from('user_notifications').update({'read_at':DateTime.now().toIso8601String()}).eq('id',n['id']);await _load();}
  catch(_){_toast('Notification could not be updated.');}
 }
 @override Widget build(BuildContext context)=>Scaffold(
  backgroundColor:_rc,appBar:AppBar(backgroundColor:_rc,title:const Text('Residential operations'),actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh))]),
  body:_loading?const Center(child:CircularProgressIndicator(color:_ro)):
   _error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[Text(_error!,style:const TextStyle(color:_rm)),TextButton(onPressed:_load,child:const Text('Retry'))]))
   :Column(children:[
    SingleChildScrollView(scrollDirection:Axis.horizontal,padding:const EdgeInsets.all(12),child:Row(children:[
     for(final x in ['Agreements','Deposits','Expenses','Notifications'])
      Padding(padding:const EdgeInsets.only(right:7),child:ChoiceChip(label:Text(x),selected:_section==x,selectedColor:const Color(0xFFFFE5D2),onSelected:(_)=>setState(()=>_section=x))),
    ])),
    Expanded(child:RefreshIndicator(onRefresh:_load,child:_section=='Agreements'?_agreementList():_section=='Deposits'?_depositList():_section=='Expenses'?_expenseList():_notificationList())),
   ]),
 );
 Widget _agreementList()=>ListView(padding:const EdgeInsets.all(15),children:[
  Row(children:[const Expanded(child:Text('Rental agreements',style:TextStyle(color:_ri,fontSize:20,fontWeight:FontWeight.w900))),
   FilledButton(onPressed:_createAgreement,style:FilledButton.styleFrom(backgroundColor:_ro),child:const Text('Create draft'))]),
  const SizedBox(height:10),
  if(_agreements.isEmpty)_empty('No agreements yet','Create a draft for an active tenant.'),
  ..._agreements.map((a)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(13),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
   Text(a['agreement_number'].toString(),style:const TextStyle(color:_ri,fontWeight:FontWeight.w900)),
   Text('Rent Rs. '+(a['monthly_rent'] as num).toStringAsFixed(0)+' • Deposit Rs. '+(a['security_deposit'] as num).toStringAsFixed(0),style:const TextStyle(color:_rm,fontSize:11)),
   Text(a['start_date'].toString()+' to '+(a['end_date']??'Open-ended').toString()+' • '+a['status'].toString(),style:const TextStyle(color:_rm,fontSize:10)),
   if(a['status']=='draft'||a['status']=='rejected')Align(alignment:Alignment.centerRight,child:FilledButton(onPressed:()=>_sendAgreement(a),style:FilledButton.styleFrom(backgroundColor:_ro),child:const Text('Send to tenant for review'))),
  ])))),
 ]);
 Widget _depositList()=>ListView(padding:const EdgeInsets.all(15),children:[
  Row(children:[const Expanded(child:Text('Security deposit ledger',style:TextStyle(color:_ri,fontSize:20,fontWeight:FontWeight.w900))),
   FilledButton(onPressed:_recordDeposit,style:FilledButton.styleFrom(backgroundColor:_ro),child:const Text('Record'))]),
  if(_deposits.isEmpty)_empty('No deposit transactions','Record deposits collected or refunded.'),
  ..._deposits.map((d)=>_card(d['transaction_type'].toString().toUpperCase(),'Rs. '+(d['amount'] as num).toStringAsFixed(2)+' • '+d['payment_method'].toString(),d['recorded_at'].toString().substring(0,10)+' • '+(d['note']??'').toString())),
 ]);
 Widget _expenseList()=>ListView(padding:const EdgeInsets.all(15),children:[
  Row(children:[const Expanded(child:Text('Property expenses',style:TextStyle(color:_ri,fontSize:20,fontWeight:FontWeight.w900))),
   FilledButton(onPressed:_createExpense,style:FilledButton.styleFrom(backgroundColor:_ro),child:const Text('Add expense'))]),
  if(_expenses.isEmpty)_empty('No expenses recorded','Add recorded costs to track property spending.'),
  ..._expenses.map((e)=>_card(e['description'].toString(),'Rs. '+(e['amount'] as num).toStringAsFixed(2)+' • '+e['category'].toString(),e['expense_date'].toString()+' • '+(e['vendor']??'').toString())),
 ]);
 Widget _notificationList()=>ListView(padding:const EdgeInsets.all(15),children:[
  const Text('Notifications',style:TextStyle(color:_ri,fontSize:20,fontWeight:FontWeight.w900)),
  if(_notifications.isEmpty)_empty('No notifications','NOOK alerts will appear here when created.'),
  ..._notifications.map((n)=>Card(color:Colors.white,child:ListTile(
   leading:Icon(n['read_at']==null?Icons.notifications_active_outlined:Icons.notifications_none,color:_ro),
   title:Text(n['title'].toString(),style:TextStyle(color:_ri,fontWeight:n['read_at']==null?FontWeight.w900:FontWeight.w500)),
   subtitle:Text(n['body'].toString(),style:const TextStyle(color:_rm,fontSize:11)),
   trailing:n['read_at']==null?TextButton(onPressed:()=>_markRead(n),child:const Text('Mark read')):null,
  ))),
 ]);
 Widget _card(String title,String sub,String foot)=>Card(color:Colors.white,child:ListTile(title:Text(title,style:const TextStyle(color:_ri,fontWeight:FontWeight.w900)),subtitle:Text(sub+'\n'+foot,style:const TextStyle(color:_rm,fontSize:11))));
 Widget _empty(String title,String detail)=>Padding(padding:const EdgeInsets.all(25),child:Column(children:[const Icon(Icons.inbox_outlined,color:_ro,size:34),const SizedBox(height:8),Text(title,style:const TextStyle(color:_ri,fontWeight:FontWeight.w900)),Text(detail,textAlign:TextAlign.center,style:const TextStyle(color:_rm,fontSize:11))]));
}
