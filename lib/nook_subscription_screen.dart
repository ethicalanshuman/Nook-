import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _subOrange=Color(0xFFF07832),_subCream=Color(0xFFFFF8EF),
 _subInk=Color(0xFF292521),_subMuted=Color(0xFF81766C),_subLine=Color(0xFFE8DFD3);

class NookSubscriptionScreen extends StatefulWidget{
 final List<Map<String,String>> properties;
 final String workspaceType;
 final String? initialPropertyId;
 const NookSubscriptionScreen({super.key,required this.properties,required this.workspaceType,this.initialPropertyId});
 @override State<NookSubscriptionScreen> createState()=>_NookSubscriptionScreenState();
}
class _NookSubscriptionScreenState extends State<NookSubscriptionScreen>{
 bool _loading=true;String? _error;String _propertyId='';
 List<Map<String,dynamic>> _plans=[],_requests=[],_subscriptions=[],_invoices=[];
 @override void initState(){super.initState();_propertyId=widget.initialPropertyId??(widget.properties.isNotEmpty?widget.properties.first['id']??'':'');_load();}
 Future<void> _load()async{
  if(mounted)setState(()=>_loading=true);
  try{
   final db=Supabase.instance.client;
   final rawPlans=await db.from('subscription_plans').select('id,name,description,monthly_price,yearly_price,max_units,max_staff,features,sort_order')
    .eq('workspace_type',widget.workspaceType).eq('is_active',true).order('sort_order');
   final plans=(rawPlans as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   List<Map<String,dynamic>> requests=[],subs=[],invoices=[];
   if(_propertyId.isNotEmpty){
    final rawRequests=await db.from('subscription_requests').select('id,plan_id,billing_cycle,status,owner_note,admin_note,created_at')
     .eq('property_id',_propertyId).order('created_at',ascending:false);
    requests=(rawRequests as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    final rawSubs=await db.from('workspace_subscriptions')
     .select('id,plan_name_snapshot,billing_cycle,price_snapshot,status,starts_at,renews_at,created_at')
     .eq('property_id',_propertyId).order('created_at',ascending:false);
    subs=(rawSubs as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    final subIds=subs.map((x)=>x['id'].toString()).toList();
    final rawInvoices=subIds.isEmpty?[]:await db.from('subscription_invoices')
     .select('id,invoice_number,amount,status,issued_at,due_at,paid_at')
     .inFilter('subscription_id',subIds).order('issued_at',ascending:false);
    invoices=(rawInvoices as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   }
   if(mounted)setState((){_plans=plans;_requests=requests;_subscriptions=subs;_invoices=invoices;_loading=false;_error=null;});
  }on PostgrestException catch(e){
   if(mounted)setState((){_loading=false;_error=e.message;});
  }catch(_){if(mounted)setState((){_loading=false;_error='Subscription details could not be loaded.';});}
 }
 void _toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
 Future<void> _request(Map<String,dynamic> plan)async{
  if(_propertyId.isEmpty){_toast('Select a property first.');return;}
  String cycle='monthly';final note=TextEditingController();final key=GlobalKey<FormState>();
  final result=await showDialog<List<String>>(context:context,builder:(c)=>StatefulBuilder(
   builder:(c,refresh)=>AlertDialog(
    title:Text('Request '+plan['name'].toString()),
    content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
     DropdownButtonFormField<String>(value:cycle,decoration:const InputDecoration(labelText:'Billing cycle'),
      items:const [DropdownMenuItem(value:'monthly',child:Text('Monthly')),DropdownMenuItem(value:'yearly',child:Text('Yearly'))],
      onChanged:(v){if(v!=null)refresh(()=>cycle=v);}),
     TextFormField(controller:note,maxLines:3,decoration:const InputDecoration(labelText:'Note (optional)')),
     const SizedBox(height:8),
     const Text('This sends a plan request to NOOK. No payment will be charged from this screen.',
      style:TextStyle(color:_subMuted,fontSize:11)),
    ])),
    actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
     FilledButton(style:FilledButton.styleFrom(backgroundColor:_subOrange),
      onPressed:()=>Navigator.pop(c,[cycle,note.text.trim()]),child:const Text('Send request'))],
   ),
  ));
  note.dispose();if(result==null)return;
  try{
   await Supabase.instance.client.from('subscription_requests').insert({
    'property_id':_propertyId,'owner_id':Supabase.instance.client.auth.currentUser!.id,
    'plan_id':plan['id'],'billing_cycle':result[0],'owner_note':result[1],
   });
   _toast('Subscription request sent for NOOK review.');await _load();
  }on PostgrestException catch(e){_toast(e.message);}
  catch(_){_toast('Request could not be submitted.');}
 }
 @override Widget build(BuildContext context){
  final selected=widget.properties.where((p)=>p['id']==_propertyId).toList();
  return Scaffold(backgroundColor:_subCream,
   appBar:AppBar(backgroundColor:_subCream,title:const Text('Subscription & plans'),
    actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh))]),
   body:_loading?const Center(child:CircularProgressIndicator(color:_subOrange)):
    _error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
     Text(_error!,style:const TextStyle(color:_subMuted)),TextButton(onPressed:_load,child:const Text('Retry')),
    ])):RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
     if(widget.properties.isEmpty)const Text('Create a property before choosing a workspace plan.',
      style:TextStyle(color:_subMuted)),
     if(widget.properties.length>1)DropdownButtonFormField<String>(
      value:_propertyId,decoration:const InputDecoration(labelText:'Property / workspace'),
      items:widget.properties.map((p)=>DropdownMenuItem(value:p['id'],child:Text(p['name']??'Property'))).toList(),
      onChanged:(v){if(v!=null)setState(()=>_propertyId=v);_load();}),
     if(selected.isNotEmpty)Text(selected.first['name']??'Workspace',
      style:const TextStyle(color:_subInk,fontSize:21,fontWeight:FontWeight.w900)),
     const SizedBox(height:5),
     const Text('Plans and limits are configured by NOOK. Prices shown here are current catalogue values.',
      style:TextStyle(color:_subMuted,fontSize:11)),
     const SizedBox(height:16),
     const Text('CURRENT SUBSCRIPTION',style:TextStyle(color:_subMuted,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2)),
     const SizedBox(height:7),
     if(_subscriptions.isEmpty)const Text('No subscription has been activated for this property.',
      style:TextStyle(color:_subMuted,fontSize:12)),
     ..._subscriptions.map((s)=>Card(color:Colors.white,child:ListTile(
      leading:const Icon(Icons.workspace_premium_outlined,color:_subOrange),
      title:Text(s['plan_name_snapshot'].toString(),style:const TextStyle(color:_subInk,fontWeight:FontWeight.w900)),
      subtitle:Text(s['billing_cycle'].toString()+' • Rs. '+(s['price_snapshot'] as num).toStringAsFixed(2),
       style:const TextStyle(color:_subMuted,fontSize:11)),
      trailing:_status(s['status'].toString()),
     ))),
     if(_invoices.isNotEmpty)...[
      const SizedBox(height:10),const Text('INVOICES',style:TextStyle(color:_subMuted,fontSize:10,fontWeight:FontWeight.w900)),
      ..._invoices.map((i)=>ListTile(contentPadding:EdgeInsets.zero,
       title:Text(i['invoice_number'].toString(),style:const TextStyle(color:_subInk,fontWeight:FontWeight.w800)),
       subtitle:Text('Rs. '+(i['amount'] as num).toStringAsFixed(2)+' • '+i['status'].toString(),
        style:const TextStyle(color:_subMuted,fontSize:11)),
       trailing:_status(i['status'].toString()))),
     ],
     const SizedBox(height:18),
     const Text('AVAILABLE PLANS',style:TextStyle(color:_subMuted,fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.2)),
     const SizedBox(height:8),
     if(_plans.isEmpty)Container(padding:const EdgeInsets.all(18),
      decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(16)),
      child:const Text('NOOK has not published plans for this workspace yet. Please check again later.',
       textAlign:TextAlign.center,style:TextStyle(color:_subMuted,fontSize:12))),
     ..._plans.map((p)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(15),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
       Text(p['name'].toString(),style:const TextStyle(color:_subInk,fontSize:17,fontWeight:FontWeight.w900)),
       if((p['description']??'').toString().isNotEmpty)Text(p['description'].toString(),
        style:const TextStyle(color:_subMuted,fontSize:11)),
       const SizedBox(height:8),
       Text('Rs. '+(p['monthly_price'] as num).toStringAsFixed(0)+' / month',
        style:const TextStyle(color:_subOrange,fontSize:19,fontWeight:FontWeight.w900)),
       Text('Rs. '+(p['yearly_price'] as num).toStringAsFixed(0)+' / year',
        style:const TextStyle(color:_subMuted,fontSize:11)),
       const SizedBox(height:8),
       Text('Units / beds: '+((p['max_units']??'Unlimited').toString())+
        ' • Staff: '+((p['max_staff']??'Unlimited').toString()),
        style:const TextStyle(color:_subMuted,fontSize:10)),
       FilledButton(onPressed:_propertyId.isEmpty?null:()=>_request(p),
        style:FilledButton.styleFrom(backgroundColor:_subOrange),
        child:const Text('Request this plan')),
      ]))),
     ..._requests.map((r)=>Card(color:Colors.white,child:ListTile(
      title:Text('Plan request • '+r['billing_cycle'].toString(),style:const TextStyle(color:_subInk,fontWeight:FontWeight.w800)),
      subtitle:Text(r['created_at'].toString(),style:const TextStyle(color:_subMuted,fontSize:10)),
      trailing:_status(r['status'].toString()),
     ))),
     const SizedBox(height:12),
     const Text('NOOK does not charge automatically here. Payment gateway checkout will be enabled after the subscription and invoice flow is formally launched.',
      style:TextStyle(color:_subMuted,fontSize:10,height:1.45)),
    ])),
  );
 }
 Widget _status(String value)=>Container(padding:const EdgeInsets.symmetric(horizontal:8,vertical:5),
  decoration:BoxDecoration(color:_subOrange.withValues(alpha:.12),borderRadius:BorderRadius.circular(18)),
  child:Text(value.toUpperCase(),style:const TextStyle(color:_subOrange,fontSize:9,fontWeight:FontWeight.w900)));
}
