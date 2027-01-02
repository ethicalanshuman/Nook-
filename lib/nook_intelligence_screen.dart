import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _insOrange=Color(0xFFF07832),_insCream=Color(0xFFFFF8EF),
 _insInk=Color(0xFF292521),_insMuted=Color(0xFF81766C),_insLine=Color(0xFFE8DFD3);

class NookIntelligenceScreen extends StatefulWidget{
 final String workspaceType;
 const NookIntelligenceScreen({super.key,required this.workspaceType});
 @override State<NookIntelligenceScreen> createState()=>_NookIntelligenceScreenState();
}
class _NookIntelligenceScreenState extends State<NookIntelligenceScreen>{
 bool _loading=true;String? _error;
 int _properties=0,_units=0,_occupied=0,_openIssues=0,_overdue=0,_billsThisMonth=0;
 double _collection=0,_verified=0,_outstanding=0;
 List<String> _insights=[];
 @override void initState(){super.initState();_load();}
 Future<void> _load()async{
  if(mounted)setState(()=>_loading=true);
  try{
   final db=Supabase.instance.client,user=db.auth.currentUser;
   if(user==null)throw Exception('Sign in to load workspace intelligence.');
   final rawProperties=await db.from('properties').select('id')
    .eq('owner_id',user.id).eq('mode',widget.workspaceType);
   final propertyIds=(rawProperties as List).map((x)=>(x as Map)['id'].toString()).toList();
   int units=0,occupied=0;
   if(widget.workspaceType=='hostel_pg'){
    final beds=propertyIds.isEmpty?[]:await db.from('hostel_beds').select('id,status')
     .inFilter('property_id',propertyIds).eq('is_active',true);
    final bedList=beds as List;
    units=bedList.length;
    occupied=bedList.where((b)=>(b as Map)['status']=='occupied').length;
   }else{
    final rows=propertyIds.isEmpty?[]:await db.from('units').select('id,unit_type,is_active')
     .inFilter('property_id',propertyIds).eq('is_active',true).neq('unit_type','floor');
    units=(rows as List).length;
   }
   final rawMembers=propertyIds.isEmpty?[]:await db.from('memberships')
    .select('id,status').inFilter('property_id',propertyIds);
   final members=(rawMembers as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   final activeMembers=members.where((m)=>m['status']=='active').toList();
   if(widget.workspaceType!='hostel_pg')occupied=activeMembers.length;
   final memberIds=activeMembers.map((m)=>m['id'].toString()).toList();
   final now=DateTime.now(),start=DateTime(now.year,now.month,1);
   final rawBills=memberIds.isEmpty?[]:await db.from('bills')
    .select('id,total_amount,status,due_date,created_at')
    .inFilter('membership_id',memberIds)
    .gte('created_at',start.toIso8601String())
    .order('created_at',ascending:false);
   final bills=(rawBills as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   final ids=bills.map((b)=>b['id'].toString()).toList();
   final rawPayments=ids.isEmpty?[]:await db.from('payment_submissions')
    .select('bill_id,amount,status').inFilter('bill_id',ids);
   final payments=(rawPayments as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
   final verifiedByBill=<String,double>{};
   for(final p in payments){
    if(p['status']=='verified'){
     final id=p['bill_id'].toString();
     verifiedByBill[id]=(verifiedByBill[id]??0)+(p['amount'] as num).toDouble();
    }
   }
   double total=0,paid=0;int overdue=0;
   for(final b in bills){
    final amount=(b['total_amount'] as num).toDouble();
    total+=amount;
    final collected=verifiedByBill[b['id'].toString()]??0;
    paid+=collected;
    final dueDate=DateTime.tryParse(b['due_date']?.toString()??'');
    if(dueDate!=null&&dueDate.isBefore(DateTime(now.year,now.month,now.day))&&amount>collected&&b['status']!='void'){
     overdue++;
    }
   }
   final rawIssues=propertyIds.isEmpty?[]:await db.from('maintenance_requests')
    .select('id,status,priority').inFilter('property_id',propertyIds);
   final issues=rawIssues as List;
   final openIssues=issues.where((x)=>!['resolved','closed'].contains((x as Map)['status'])).length;
   final insights=<String>[];
   final dueAmount=(total-paid).clamp(0,total).toDouble();
   if(overdue>0)insights.add(overdue.toString()+' bills are past their due date. Review these accounts before sending reminders.');
   if(dueAmount>0)insights.add('Current-month outstanding balance is Rs. '+dueAmount.toStringAsFixed(0)+'. Verified payments only are counted as collected.');
   if(units>0&&occupied<units)insights.add((units-occupied).toString()+' units or beds are not occupied. Check availability and listing status.');
   if(openIssues>0)insights.add(openIssues.toString()+' maintenance requests remain unresolved. Review priority and status.');
   if(insights.isEmpty)insights.add('No current-month collection or maintenance alerts were detected in the available records.');
   if(mounted)setState((){
    _properties=propertyIds.length;_units=units;_occupied=occupied;
    _openIssues=openIssues;_overdue=overdue;_billsThisMonth=bills.length;
    _collection=total;_verified=paid;_outstanding=dueAmount;
    _insights=insights;_loading=false;_error=null;
   });
  }on PostgrestException catch(e){
   if(mounted)setState((){_loading=false;_error=e.message;});
  }catch(e){
   if(mounted)setState((){_loading=false;_error=e.toString().replaceFirst('Exception: ','');});
  }
 }
 String get _unitLabel=>widget.workspaceType=='hostel_pg'?'Beds':'Units';
 double get _occupancy=>_units==0?0:(_occupied/_units).clamp(0,1).toDouble()*100;
 @override Widget build(BuildContext context)=>Scaffold(
  backgroundColor:_insCream,
  appBar:AppBar(backgroundColor:_insCream,title:const Text('NOOK Intelligence'),
   actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh_rounded))]),
  body:_loading?const Center(child:CircularProgressIndicator(color:_insOrange)):
   _error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
    Text(_error!,style:const TextStyle(color:_insMuted)),TextButton(onPressed:_load,child:const Text('Retry')),
   ])):RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
    Container(padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:_insInk,borderRadius:BorderRadius.circular(20)),
     child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('INSIGHTS FROM LIVE RECORDS',style:TextStyle(color:Color(0xFFFFC49E),fontSize:10,fontWeight:FontWeight.w900,letterSpacing:1.3)),
      const SizedBox(height:8),const Text('Know what needs attention.',style:TextStyle(color:Colors.white,fontSize:23,fontWeight:FontWeight.w900)),
      const SizedBox(height:5),Text('Updated '+DateTime.now().toLocal().toString().substring(0,16),
       style:const TextStyle(color:Color(0xFFE8DFD3),fontSize:10)),
     ])),
    const SizedBox(height:15),
    GridView.count(shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),crossAxisCount:2,
     mainAxisSpacing:9,crossAxisSpacing:9,childAspectRatio:1.6,children:[
      _metric('Properties',_properties.toString(),Icons.apartment_outlined),
      _metric(_unitLabel,_units.toString(),Icons.meeting_room_outlined),
      _metric('Occupied',_occupied.toString(),Icons.people_outline),
      _metric('Occupancy',_occupancy.toStringAsFixed(1)+'%',Icons.pie_chart_outline),
      _metric('Open maintenance',_openIssues.toString(),Icons.handyman_outlined),
      _metric('Overdue bills',_overdue.toString(),Icons.warning_amber_outlined),
    ]),
    const SizedBox(height:16),
    const Text('CURRENT-MONTH FINANCIALS',style:TextStyle(color:_insMuted,fontWeight:FontWeight.w900,fontSize:10,letterSpacing:1.2)),
    const SizedBox(height:8),
    _financeCard('Bills issued this month',_billsThisMonth.toString()+' bills'),
    _financeCard('Amount billed',_money(_collection)),
    _financeCard('Verified collection',_money(_verified)),
    _financeCard('Outstanding',_money(_outstanding)),
    const SizedBox(height:16),
    const Text('RECOMMENDATIONS',style:TextStyle(color:_insMuted,fontWeight:FontWeight.w900,fontSize:10,letterSpacing:1.2)),
    const SizedBox(height:8),
    ..._insights.map((x)=>Card(color:Colors.white,child:ListTile(
     leading:const Icon(Icons.lightbulb_outline,color:_insOrange),
     title:Text(x,style:const TextStyle(color:_insInk,fontSize:12,height:1.4)),
    ))),
    const SizedBox(height:12),
    const Text('These recommendations are rule-based summaries of recorded NOOK data. Expense analytics, predictive forecasts and automated push reminders are not shown until their supporting records and permissions are configured.',
     style:TextStyle(color:_insMuted,fontSize:10,height:1.45)),
  ])),
 );
 String _money(double v)=>'Rs. '+v.toStringAsFixed(2);
 Widget _metric(String title,String value,IconData icon)=>Container(
  padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(15),border:Border.all(color:_insLine)),
  child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
   Icon(icon,color:_insOrange,size:20),
   Text(value,style:const TextStyle(color:_insInk,fontSize:20,fontWeight:FontWeight.w900)),
   Text(title,style:const TextStyle(color:_insMuted,fontSize:10)),
  ]));
 Widget _financeCard(String label,String value)=>Container(
  margin:const EdgeInsets.only(bottom:7),padding:const EdgeInsets.all(14),
  decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(13),border:Border.all(color:_insLine)),
  child:Row(children:[Expanded(child:Text(label,style:const TextStyle(color:_insMuted,fontSize:11))),
   Text(value,style:const TextStyle(color:_insInk,fontSize:14,fontWeight:FontWeight.w900))]));
}
