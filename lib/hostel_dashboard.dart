import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'nook_subscription_screen.dart';
import 'nook_intelligence_screen.dart';

const _o=Color(0xFFF07832), _bg=Color(0xFFFFF8EF), _ink=Color(0xFF292521),
  _muted=Color(0xFF81766C), _line=Color(0xFFE8DFD3);

class HostelOwnerDashboard extends StatefulWidget {
  const HostelOwnerDashboard({super.key});
  @override State<HostelOwnerDashboard> createState()=>_HostelOwnerDashboardState();
}

class _HostelOwnerDashboardState extends State<HostelOwnerDashboard> {
  static const _key='nook_hostel_workspace_v1';
  int _tab=0;
  bool _loading=true;
  String _name='Your Hostel', _city='', _propertyId='';
  final rooms=<Map<String,dynamic>>[], residents=<Map<String,dynamic>>[],
    fees=<Map<String,dynamic>>[], complaints=<Map<String,dynamic>>[],
    notices=<Map<String,dynamic>>[], staff=<Map<String,dynamic>>[];

  int get _beds=>rooms.fold(0,(n,r)=>n+((r['beds'] as List?)?.length??0));
  int get _occupied=>rooms.fold(0,(n,r)=>n+(r['beds'] as List).where((b)=>b['status']=='Occupied').length);
  int get _vacant=>rooms.fold(0,(n,r)=>n+(r['beds'] as List).where((b)=>b['status']=='Vacant').length);
  double get _pending=>fees.where((f)=>f['status']=='Pending'||f['status']=='Partially Paid').fold(0.0,(n,f)=>n+(f['total'] as num).toDouble());

  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    try {
      final p=await SharedPreferences.getInstance(), raw=p.getString(_key);
      if(raw!=null){
        final d=jsonDecode(raw) as Map<String,dynamic>;
        _name=d['name']?.toString()??_name; _city=d['city']?.toString()??''; _propertyId=d['propertyId']?.toString()??'';
        _restore(rooms,d['rooms']); _restore(residents,d['residents']);
        _restore(fees,d['fees']); _restore(complaints,d['complaints']);
        _restore(notices,d['notices']); _restore(staff,d['staff']);
      }
    } catch (_) {}
    try{await _syncHostelFromCloud();}catch(_){/* Keep last locally saved records if cloud is unavailable. */}
    if(mounted)setState(()=>_loading=false);
  }
  void _restore(List<Map<String,dynamic>> target,dynamic data){
    if(data is List)target.addAll(data.whereType<Map>().map((x)=>Map<String,dynamic>.from(x)));
  }
  Future<void> _syncHostelFromCloud() async {
    final client=Supabase.instance.client;
    final user=client.auth.currentUser;
    if(user==null)return;
    final rows=await client.from('properties').select('id,name,address')
      .eq('owner_id',user.id).eq('mode','hostel_pg')
      .order('created_at',ascending:false).limit(1);
    if((rows as List).isEmpty)return;
    final property=Map<String,dynamic>.from(rows.first as Map);
    final address=Map<String,dynamic>.from(property['address'] as Map? ?? {});
    _propertyId=property['id'].toString();
    _name=property['name']?.toString()??_name;
    _city=address['city']?.toString()??_city;
    rooms.clear();residents.clear();fees.clear();complaints.clear();notices.clear();staff.clear();

    final floorRows=await client.from('units').select('id,label')
      .eq('property_id',_propertyId).eq('unit_type','floor').eq('is_active',true);
    final floorNames=<String,String>{for(final raw in floorRows as List)
      (raw as Map)['id'].toString():(raw)['label'].toString()};
    final unitRows=await client.from('units').select('id,label,capacity,base_rent,parent_unit_id')
      .eq('property_id',_propertyId).eq('unit_type','room')
      .eq('is_active',true).order('created_at');
    for(final raw in unitRows as List){
      final unit=Map<String,dynamic>.from(raw as Map);
      final bedRows=await client.from('hostel_beds')
        .select('id,label,status,monthly_fee')
        .eq('room_unit_id',unit['id']).eq('is_active',true).order('created_at');
      rooms.add({
        'id':unit['id'],'name':unit['label'],'floor':floorNames[unit['parent_unit_id']?.toString()]??'Floor not set',
        'rent':(unit['base_rent'] as num).toDouble(),
        'beds':(bedRows as List).map((rawBed){
          final bed=Map<String,dynamic>.from(rawBed as Map);
          return {
            'id':bed['id'],'label':bed['label'],
            'status':bed['status']=='occupied'?'Occupied':
              bed['status']=='reserved'?'Reserved':
              bed['status']=='under_maintenance'?'Under Maintenance':'Vacant',
            'residentId':'',
          };
        }).toList(),
      });
    }

    final memberRows=await client.from('memberships')
      .select('id,unit_id,user_id,bed_id,status,rent_amount,security_deposit,start_date,profiles(display_name,email,phone),units(label)')
      .eq('property_id',_propertyId).eq('status','active').order('created_at',ascending:false);
    final members=(memberRows as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
    final memberIds=members.map((m)=>m['id'].toString()).toList();
    for(final m in members){
      final profile=Map<String,dynamic>.from(m['profiles'] as Map? ?? {});
      final unit=Map<String,dynamic>.from(m['units'] as Map? ?? {});
      residents.add({
        'id':m['id'].toString(),'userId':m['user_id'].toString(),
        'name':profile['display_name']?.toString()??'Resident',
        'phone':profile['phone']?.toString()??'','email':profile['email']?.toString()??'',
        'room':unit['label']?.toString()??'','bedId':m['bed_id']?.toString()??'',
        'bed':'','deposit':(m['security_deposit'] as num).toDouble(),
        'rent':(m['rent_amount'] as num).toDouble(),'status':'Active',
      });
      if(m['bed_id']!=null){
        for(final room in rooms){
          for(final bed in (room['beds'] as List)){
            if(bed['id'].toString()==m['bed_id'].toString()){
              bed['status']='Occupied';bed['residentId']=m['id'].toString();
              residents.last['bed']=bed['label'];
            }
          }
        }
      }
    }

    if(memberIds.isNotEmpty){
      final billRows=await client.from('bills')
        .select('id,membership_id,period_start,rent_amount,utility_amount,fees_amount,total_amount,status,created_at')
        .inFilter('membership_id',memberIds).order('created_at',ascending:false);
      final billIds=(billRows as List).map((b)=>(b as Map)['id'].toString()).toList();
      final paymentRows=billIds.isEmpty?[]:await client.from('payment_submissions')
        .select('bill_id,amount,status').inFilter('bill_id',billIds);
      final verifiedByBill=<String,double>{};
      for(final rawPayment in paymentRows as List){
        final payment=Map<String,dynamic>.from(rawPayment as Map);
        if(payment['status']=='verified'){
          final key=payment['bill_id'].toString();
          verifiedByBill[key]=(verifiedByBill[key]??0)+(payment['amount'] as num).toDouble();
        }
      }
      for(final raw in billRows){
        final bill=Map<String,dynamic>.from(raw as Map);
        Map<String,dynamic>? resident;
        for(final candidate in members){
          if(candidate['id'].toString()==bill['membership_id'].toString()){
            resident=candidate;
            break;
          }
        }
        if(resident==null)continue;
        final profile=Map<String,dynamic>.from(resident['profiles'] as Map? ?? {});
        final gross=(bill['total_amount'] as num).toDouble();
        final paid=verifiedByBill[bill['id'].toString()]??0;
        final outstanding=(gross-paid).clamp(0,gross).toDouble();
        fees.add({
          'id':bill['id'].toString(),'residentId':bill['membership_id'].toString(),
          'resident':profile['display_name']?.toString()??'Resident',
          'unit':(resident['units'] as Map?)?['label']?.toString()??'',
          'month':bill['period_start'].toString().substring(0,7),
          'hostel':(bill['rent_amount'] as num).toDouble(),
          'electricity':(bill['utility_amount'] as num).toDouble(),
          'mess':(bill['fees_amount'] as num).toDouble(),
          'total':outstanding,'billTotal':gross,'paid':paid,
          'status':outstanding<=0?'Paid':paid>0?'Partially Paid':'Pending',
        });
      }
    }

    final issues=await client.from('maintenance_requests')
      .select('id,title,description,status,priority,created_at')
      .eq('property_id',_propertyId).order('created_at',ascending:false);
    for(final raw in issues as List){
      final issue=Map<String,dynamic>.from(raw as Map);
      complaints.add({'id':issue['id'].toString(),'title':issue['title'].toString(),
        'description':issue['description'].toString(),'status':issue['status'].toString()});
    }
    final noticeRows=await client.from('hostel_notices')
      .select('id,title,body,status,created_at')
      .eq('property_id',_propertyId).order('created_at',ascending:false);
    for(final raw in noticeRows as List){
      final n=Map<String,dynamic>.from(raw as Map);
      notices.add({'id':n['id'].toString(),'title':n['title'].toString(),
        'description':n['body'].toString(),'status':n['status'].toString()});
    }
    final staffRows=await client.from('property_staff')
      .select('id,display_name,job_title,phone,status')
      .eq('property_id',_propertyId).order('created_at',ascending:false);
    for(final raw in staffRows as List){
      final person=Map<String,dynamic>.from(raw as Map);
      staff.add({'id':person['id'].toString(),'name':person['display_name'].toString(),
        'role':person['job_title'].toString(),'phone':person['phone']?.toString()??'',
        'status':person['status'].toString()});
    }
    await _save();
  }

  Future<void> _save() async {
    final p=await SharedPreferences.getInstance();
    await p.setString(_key,jsonEncode({'name':_name,'city':_city,'propertyId':_propertyId,'rooms':rooms,
      'residents':residents,'fees':fees,'complaints':complaints,'notices':notices,'staff':staff}));
  }
  void _changed(){if(mounted)setState((){});_save();}
  void _msg(String s)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));

  Future<Map<String,String>?> _formDialog(String title,List<String> labels) async {
    final cs=List.generate(labels.length,(_)=>TextEditingController());
    final key=GlobalKey<FormState>();
    final result=await showDialog<Map<String,String>>(context:context,builder:(c)=>AlertDialog(
      title:Text(title),
      content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,
        children:List.generate(labels.length,(i)=>Padding(padding:const EdgeInsets.only(bottom:10),
          child:TextFormField(controller:cs[i],
            keyboardType:labels[i].contains('₹')||labels[i].toLowerCase().contains('beds')||labels[i].toLowerCase().contains('phone')
              ? const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
            validator:(v)=>v==null||v.trim().isEmpty?'Required':null,
            decoration:InputDecoration(labelText:labels[i],filled:true,fillColor:const Color(0xFFFFFCFA),
              border:OutlineInputBorder(borderRadius:BorderRadius.circular(12))))))))),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_o),onPressed:(){
          if(!key.currentState!.validate())return;
          Navigator.pop(c,{for(var i=0;i<labels.length;i++)'${i}':cs[i].text.trim()});
        },child:const Text('Save'))]));
    for(final c in cs){c.dispose();}
    return result;
  }

  Future<void> _createHostel() async {
    if (_propertyId.isNotEmpty) { _msg('This hostel workspace is already linked to a property.'); return; }
    final d = await _formDialog('Create your hostel property', [
      'Hostel name', 'City', 'Full address', 'Number of rooms', 'Total beds', 'Monthly fee per bed (₹)',
    ]);
    if (d == null) return;
    final roomCount = int.tryParse(d['3'] ?? '') ?? 0;
    final bedCount = int.tryParse(d['4'] ?? '') ?? 0;
    final monthlyFee = double.tryParse(d['5'] ?? '') ?? -1;
    if (roomCount < 1 || roomCount > 100 || bedCount < 1 || bedCount > 1000 ||
        monthlyFee < 0 || d['0']!.trim().isEmpty || d['1']!.trim().isEmpty || d['2']!.trim().isEmpty) {
      _msg('Check hostel name, address, room count, bed count and fee.'); return;
    }
    try {
      final response = await Supabase.instance.client.functions.invoke('nook-property-access', body: {
        'action':'create_property','name':d['0']!.trim(),'city':d['1']!.trim(),
        'address':d['2']!.trim(),'category':'Hostel','mode':'hostel_pg',
        'room_count':roomCount,'bed_count':bedCount,'monthly_fee':monthlyFee,
      });
      if (response.status < 200 || response.status >= 300 || response.data is! Map) {
        throw Exception('Hostel could not be created.');
      }
      final payload = Map<String,dynamic>.from(response.data as Map);
      final property = Map<String,dynamic>.from(payload['property'] as Map);
      final id = property['id'].toString();
      final client = Supabase.instance.client;
      final unitRows = await client.from('units').select('id,label,capacity,base_rent')
        .eq('property_id',id).order('created_at');
      final mappedRooms=<Map<String,dynamic>>[];
      for(final raw in unitRows as List){
        final unit=Map<String,dynamic>.from(raw as Map);
        final bedRows=await client.from('hostel_beds').select('id,label,status,monthly_fee')
          .eq('room_unit_id',unit['id']).order('created_at');
        mappedRooms.add({
          'id':unit['id'],'name':unit['label'],'floor':'Floor not set',
          'rent':(unit['base_rent'] as num).toDouble(),
          'beds':(bedRows as List).map((rawBed){
            final bed=Map<String,dynamic>.from(rawBed as Map);
            return {'id':bed['id'],'label':bed['label'],
              'status':bed['status']=='occupied'?'Occupied':
                bed['status']=='reserved'?'Reserved':
                bed['status']=='under_maintenance'?'Under Maintenance':'Vacant',
              'residentId':''};
          }).toList(),
        });
      }
      _propertyId=id;_name=d['0']!.trim();_city=d['1']!.trim();
      rooms..clear()..addAll(mappedRooms);
      _changed();
      final code=payload['building_code']?.toString()??'';
      if(!mounted)return;
      await showDialog<void>(context:context,barrierDismissible:false,builder:(dialogContext)=>AlertDialog(
        title:const Text('Hostel created'),
        content:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('Your hostel, rooms and beds have been saved. This joining code is shown once. Share it only with residents you want to invite.'),
          const SizedBox(height:15),
          Container(width:double.infinity,padding:const EdgeInsets.all(14),
            decoration:BoxDecoration(color:const Color(0xFFFFF0E5),borderRadius:BorderRadius.circular(14)),
            child:SelectableText(code,textAlign:TextAlign.center,
              style:const TextStyle(fontSize:22,letterSpacing:2,fontWeight:FontWeight.w900))),
        ]),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(dialogContext),child:const Text('Close')),
          FilledButton.icon(onPressed:()async{
            await Clipboard.setData(ClipboardData(text:code));
            if(dialogContext.mounted)ScaffoldMessenger.of(dialogContext).showSnackBar(
              const SnackBar(content:Text('Joining code copied.')));
          },style:FilledButton.styleFrom(backgroundColor:_o),
            icon:const Icon(Icons.copy,size:16),label:const Text('Copy code')),
        ],
      ));
    } on FunctionException catch(error) {
      _msg('Hostel setup failed: ${error.details}');
    } catch(_) {
      _msg('Hostel setup could not be completed. Please try again.');
    }
  }

  Future<void> _addRoom() async {
    if(_propertyId.isEmpty){_msg('Set up your hostel property first.');await _createHostel();return;}
    final d=await _formDialog('Create room',['Room / room number','Floor','Number of beds','Monthly fee per bed (₹)']);
    if(d==null)return;
    final count=int.tryParse(d['2']!)??0, rent=double.tryParse(d['3']!)??-1;
    if(d['0']!.trim().isEmpty||d['1']!.trim().isEmpty||count<1||count>50||rent<0){
      _msg('Enter a room number, floor, valid bed count and fee.');return;
    }
    try{
      final client=Supabase.instance.client;
      final floorName=d['1']!.trim();
      final floorRows=await client.from('units').select('id')
        .eq('property_id',_propertyId).eq('unit_type','floor')
        .eq('label',floorName).limit(1);
      String? floorId;
      if((floorRows as List).isNotEmpty)floorId=(floorRows.first as Map)['id'].toString();
      if(floorId==null){
        final floor=await client.from('units').insert({
          'property_id':_propertyId,'label':floorName,'unit_type':'floor',
          'capacity':count,'base_rent':0,'is_active':true,
        }).select('id').single();
        floorId=floor['id'].toString();
      }
      final room=await client.from('units').insert({
        'property_id':_propertyId,'parent_unit_id':floorId,
        'label':d['0']!.trim(),'unit_type':'room','capacity':count,
        'base_rent':rent,'is_active':true,
      }).select('id').single();
      final roomId=room['id'].toString();
      try{
        await client.from('hostel_beds').insert(List.generate(count,(i)=>{
          'property_id':_propertyId,'room_unit_id':roomId,
          'label':'Bed ${i+1}','status':'vacant','monthly_fee':rent,
        }));
      }catch(error){
        await client.from('units').delete().eq('id',roomId);
        rethrow;
      }
      await _syncHostelFromCloud();
      _changed();
      _msg('Room and ${count} vacant beds saved.');
    }on PostgrestException catch(error){
      _msg('Room could not be saved: ${error.message}');
    }catch(_){
      _msg('Room setup could not be completed. Please try again.');
    }
  }
  Future<void> _addResident() async {
    if(_propertyId.isNotEmpty){
      _msg('Residents must create an account with the hostel joining code, then you can approve and allocate a bed from Resident joining requests.');
      await _openJoinRequests();
      return;
    }
    if(_vacant==0){_msg('Add a vacant bed before admitting a resident.');return;}
    final options=<String,Map<String,dynamic>>{};
    for(final r in rooms){for(final b in (r['beds'] as List)){
      if(b['status']=='Vacant')options['${r['id']}|${b['label']}']={'room':r,'bed':b};
    }}
    String selected=options.keys.first;
    final name=TextEditingController(),phone=TextEditingController(),deposit=TextEditingController(text:'0');
    final key=GlobalKey<FormState>();
    final d=await showDialog<Map<String,String>>(context:context,builder:(c)=>StatefulBuilder(builder:(c,ss)=>AlertDialog(
      title:const Text('Admit resident'),
      content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
        _field(name,'Resident full name'),_field(phone,'Phone number',numeric:true),_field(deposit,'Security deposit (₹)',numeric:true),
        DropdownButtonFormField<String>(value:selected,isExpanded:true,decoration:const InputDecoration(labelText:'Allocate bed'),
          items:options.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text('${e.value['room']['name']} • ${e.value['bed']['label']}'))).toList(),
          onChanged:(v){if(v!=null)ss(()=>selected=v);}),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_o),onPressed:(){
          if(!key.currentState!.validate())return;
          Navigator.pop(c,{'name':name.text.trim(),'phone':phone.text.trim(),'deposit':deposit.text.trim(),'bed':selected});
        },child:const Text('Admit'))])));
    name.dispose();phone.dispose();deposit.dispose();
    if(d==null)return;
    final target=options[d['bed']]!, room=target['room'] as Map<String,dynamic>, bed=target['bed'] as Map;
    final id=DateTime.now().microsecondsSinceEpoch.toString();
    bed['status']='Occupied';bed['residentId']=id;
    residents.insert(0,{'id':id,'name':d['name'],'phone':d['phone'],'deposit':double.tryParse(d['deposit']!)??0,
      'room':room['name'],'floor':room['floor'],'bed':bed['label'],'status':'Active','joinedAt':DateTime.now().toIso8601String()});
    _changed();
  }
  Future<void> _checkout(Map<String,dynamic> r) async {
    final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Confirm check-out'),
      content:Text('Check out ${r['name']} and make the assigned bed vacant?'),
      actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Confirm'))]));
    if(ok!=true)return;
    if(_propertyId.isNotEmpty){
      try{
        await Supabase.instance.client.rpc('nook_checkout_hostel_membership',params:{
          'p_membership_id':r['id'],'p_owner_id':Supabase.instance.client.auth.currentUser!.id,
        });
        await _syncHostelFromCloud();_changed();
        _msg('Resident checked out and bed marked vacant.');
      }on PostgrestException catch(error){
        _msg('Check-out failed: ${error.message}');
      }catch(_){_msg('Check-out could not be completed.');}
      return;
    }
    r['status']='Checked out';r['checkedOutAt']=DateTime.now().toIso8601String();
    for(final room in rooms){for(final b in (room['beds'] as List)){
      if(b['residentId']==r['id']){b['status']='Vacant';b['residentId']='';}
    }}
    _changed();
  }
  Future<void> _bedAction(Map<String,dynamic> room,Map bed) async {
    final status=await showModalBottomSheet<String>(context:context,showDragHandle:true,builder:(c)=>SafeArea(
      child:Column(mainAxisSize:MainAxisSize.min,children:[
        ListTile(title:Text('${room['name']} • ${bed['label']}'),subtitle:Text('${bed['status']}')),
        for(final s in (bed['status']=='Occupied'?['Reserved','Under Maintenance']:['Vacant','Reserved','Under Maintenance']))
          ListTile(title:Text('Set ${s}'),leading:const Icon(Icons.bed_outlined,color:_o),onTap:()=>Navigator.pop(c,s)),
        if(bed['status']=='Occupied')ListTile(title:const Text('Check out resident'),leading:const Icon(Icons.logout,color:Colors.red),onTap:()=>Navigator.pop(c,'Checkout')),
      ])));
    if(status==null)return;
    if(_propertyId.isNotEmpty){
      if(status=='Checkout'){
        Map<String,dynamic>? resident;
        for(final candidate in residents){if(candidate['id']==bed['residentId']){resident=candidate;break;}}
        if(resident==null){_msg('Resident record not found. Refresh and try again.');return;}
        await _checkout(resident);
        return;
      }
      try{
        final dbStatus=status=='Vacant'?'vacant':status=='Reserved'?'reserved':'under_maintenance';
        await Supabase.instance.client.from('hostel_beds').update({
          'status':dbStatus,'updated_at':DateTime.now().toIso8601String(),
        }).eq('id',bed['id']).eq('property_id',_propertyId);
        await _syncHostelFromCloud();_changed();
      }on PostgrestException catch(error){_msg('Bed status could not be updated: ${error.message}');}
      catch(_){_msg('Bed status could not be updated.');}
      return;
    }
    if(status=='Checkout'){
      for(final resident in residents.where((r)=>r['id']==bed['residentId'])){
        resident['status']='Checked out';resident['checkedOutAt']=DateTime.now().toIso8601String();
      }
      bed['status']='Vacant';bed['residentId']='';
    }else{bed['status']=status;if(status=='Vacant')bed['residentId']='';}
    _changed();
  }
  Future<void> _createFee() async {
    if(_propertyId.isEmpty){_msg('Create your hostel property before billing.');await _createHostel();return;}
    final active=residents.where((r)=>r['status']=='Active').toList();
    if(active.isEmpty){_msg('Approve a resident joining request before creating a bill.');return;}
    String id=active.first['id'].toString();
    final base=TextEditingController(text:(active.first['rent']??0).toString());
    final power=TextEditingController(text:'0'),mess=TextEditingController(text:'0');
    final key=GlobalKey<FormState>();
    final d=await showDialog<Map<String,String>>(context:context,builder:(c)=>StatefulBuilder(builder:(c,ss)=>AlertDialog(
      title:const Text('Create monthly hostel bill'),
      content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(value:id,isExpanded:true,decoration:const InputDecoration(labelText:'Resident'),
          items:active.map((r)=>DropdownMenuItem(value:r['id'].toString(),child:Text('${r["name"]} • ${r["room"]}'))).toList(),
          onChanged:(v){if(v!=null)ss((){
            id=v;
            final selected=active.firstWhere((r)=>r['id'].toString()==v);
            base.text=(selected['rent']??0).toString();
          });}),
        _field(base,'Hostel fee (₹)',numeric:true),
        _field(power,'Electricity charge (₹)',numeric:true),
        _field(mess,'Mess charges (₹)',numeric:true),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_o),onPressed:(){
          if(!key.currentState!.validate())return;
          Navigator.pop(c,{'id':id,'base':base.text.trim(),'power':power.text.trim(),'mess':mess.text.trim()});
        },child:const Text('Create bill'))])));
    base.dispose();power.dispose();mess.dispose();
    if(d==null)return;
    final resident=active.firstWhere((r)=>r['id'].toString()==d['id']);
    final rent=double.tryParse(d['base']!)??-1;
    final electricity=double.tryParse(d['power']!)??-1;
    final food=double.tryParse(d['mess']!)??-1;
    if(rent<0||electricity<0||food<0){_msg('Charges cannot be negative.');return;}
    final now=DateTime.now();
    final periodStart=DateTime(now.year,now.month,1);
    final periodEnd=DateTime(now.year,now.month+1,0);
    final dueDate=DateTime(now.year,now.month,now.day+7);
    try{
      final result=await Supabase.instance.client.from('bills').insert({
        'membership_id':resident['id'],
        'period_start':periodStart.toIso8601String().substring(0,10),
        'period_end':periodEnd.toIso8601String().substring(0,10),
        'rent_amount':rent,
        'utility_amount':electricity,
        'fees_amount':food,
        'credits_amount':0,
        'status':'issued',
        'due_date':dueDate.toIso8601String().substring(0,10),
        'created_by':Supabase.instance.client.auth.currentUser!.id,
      }).select('id,total_amount,status').single();
      final billId=result['id'].toString();
      final items=[
        {'bill_id':billId,'category':'rent','label':'Hostel fee','quantity':1,'unit_price':rent,'amount':rent},
        {'bill_id':billId,'category':'electricity','label':'Electricity','quantity':1,'unit_price':electricity,'amount':electricity},
        {'bill_id':billId,'category':'mess','label':'Mess charges','quantity':1,'unit_price':food,'amount':food},
      ];
      await Supabase.instance.client.from('bill_line_items').insert(items);
      await _syncHostelFromCloud();_changed();
      _msg('Monthly bill created and saved.');
    }on PostgrestException catch(error){
      if(error.code=='23505'){
        _msg('A bill for this resident and month already exists.');
      }else{
        _msg('Bill could not be created: ${error.message}');
      }
    }catch(_){_msg('Bill could not be created. Please try again.');}
  }

  Future<void> _markPaid(Map<String,dynamic> bill) async {
    if(_propertyId.isEmpty||bill['id']==null){_msg('Only cloud-generated bills can receive a verified payment record.');return;}
    final amount=TextEditingController(text:(bill['total'] as num).toStringAsFixed(2));
    final method=TextEditingController(text:'cash');
    final reference=TextEditingController();
    final key=GlobalKey<FormState>();
    final d=await showDialog<Map<String,String>>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Record payment received'),
      content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text('Resident: ${bill["resident"]} • Outstanding amount ₹${(bill["total"] as num).toStringAsFixed(2)}',
          style:const TextStyle(color:_muted,fontSize:12)),
        _field(amount,'Amount received (₹)',numeric:true),
        DropdownButtonFormField<String>(value:'cash',decoration:const InputDecoration(labelText:'Payment method'),
          items:const [
            DropdownMenuItem(value:'cash',child:Text('Cash')),
            DropdownMenuItem(value:'bank_transfer',child:Text('Bank transfer')),
            DropdownMenuItem(value:'upi_manual',child:Text('UPI (manual confirmation)')),
            DropdownMenuItem(value:'other_manual',child:Text('Other manual')),
          ],
          onChanged:(v){if(v!=null)method.text=v;}),
        TextFormField(controller:reference,decoration:const InputDecoration(labelText:'Reference / receipt number (optional)')),
      ])),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_o),onPressed:(){
          if(!(key.currentState?.validate()??false))return;
          Navigator.pop(c,{'amount':amount.text.trim(),'method':method.text,'reference':reference.text.trim()});
        },child:const Text('Confirm receipt')),
      ],
    ));
    amount.dispose();method.dispose();reference.dispose();
    if(d==null)return;
    final received=double.tryParse(d['amount']??'')??0;
    if(received<=0){_msg('Enter a valid amount received.');return;}
    try{
      await Supabase.instance.client.rpc('nook_record_manual_payment',params:{
        'p_bill_id':bill['id'],
        'p_owner_id':Supabase.instance.client.auth.currentUser!.id,
        'p_amount':received,
        'p_method':d['method'],
        'p_reference':d['reference'],
      });
      await _syncHostelFromCloud();_changed();
      _msg('Manual payment recorded and marked as verified.');
    }on PostgrestException catch(error){
      _msg('Payment not recorded: ${error.message}');
    }catch(_){_msg('Payment could not be recorded. Please try again.');}
  }

  Future<void> _profile() async {
    final a=TextEditingController(text:_name),b=TextEditingController(text:_city);
    final d=await showDialog<List<String>>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Hostel profile'),content:Column(mainAxisSize:MainAxisSize.min,children:[_field(a,'Hostel name'),_field(b,'City')]),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(onPressed:()=>a.text.trim().isEmpty?null:Navigator.pop(c,[a.text.trim(),b.text.trim()]),child:const Text('Save'))]));
    a.dispose();b.dispose();
    if(d!=null){
      _name=d[0];_city=d[1];
      if(_propertyId.isNotEmpty){
        try{
          await Supabase.instance.client.from('properties').update({
            'name':_name,'address':{'city':_city},
          }).eq('id',_propertyId);
          await _syncHostelFromCloud();
        }on PostgrestException catch(error){
          _msg('Profile could not be updated: ${error.message}');
          return;
        }catch(_){_msg('Profile could not be updated.');return;}
      }
      _changed();
    }
  }
  Future<void> _openJoinRequests() async {
    if (_propertyId.isEmpty) {
      _msg('Create your hostel property before reviewing resident requests.');
      await _createHostel();
      return;
    }
    await Navigator.push(context,MaterialPageRoute(
      builder: (_) => _HostelJoinRequestsPage(propertyId:_propertyId),
    ));
  }

  Future<void> _utility(String kind) async {
    if(kind=='intelligence'){
      if(_propertyId.isEmpty){_msg('Create your hostel property first.');await _createHostel();return;}
      await Navigator.push(context,MaterialPageRoute(builder:(_)=>const NookIntelligenceScreen(workspaceType:'hostel_pg')));
      return;
    }

    if(kind=='subscription'){
      if(_propertyId.isEmpty){_msg('Create your hostel property first.');await _createHostel();return;}
      await Navigator.push(context,MaterialPageRoute(builder:(_)=>NookSubscriptionScreen(
        properties:[{'id':_propertyId,'name':_name}],workspaceType:'hostel',initialPropertyId:_propertyId)));
      return;
    }
    if(_propertyId.isEmpty){_msg('Create your hostel property first.');await _createHostel();return;}
    final records=switch(kind){'complaint'=>complaints,'notice'=>notices,_=>staff};
    await Navigator.push(context,MaterialPageRoute(builder:(_)=>_HostelRecordsPage(
      kind:kind,records:records,
      onAdd:()=>_addUtilityRecord(kind),
      onStatusChanged:(record,status)=>_updateComplaintStatus(record,status),
    )));
  }

  Future<void> _addUtilityRecord(String kind) async {
    final labels=switch(kind){'complaint'=>['Issue title','Description'], 'notice'=>['Notice title','Notice details'],_=>['Staff name','Role / designation','Phone number']};
    final d=await _formDialog(switch(kind){'complaint'=>'New complaint','notice'=>'New notice',_=>'Add staff'},labels);
    if(d==null)return;
    try{
      final db=Supabase.instance.client;
      if(kind=='complaint'){
        await db.from('maintenance_requests').insert({
          'property_id':_propertyId,'raised_by':db.auth.currentUser!.id,
          'title':d['0'],'description':d['1'],'priority':'normal','status':'open',
        });
      }else if(kind=='notice'){
        await db.from('hostel_notices').insert({
          'property_id':_propertyId,'created_by':db.auth.currentUser!.id,
          'title':d['0'],'body':d['1'],'audience':'residents','status':'published',
        });
      }else{
        await db.from('property_staff').insert({
          'property_id':_propertyId,'display_name':d['0'],
          'job_title':d['1'],'phone':d['2'],'status':'active',
        });
      }
      await _syncHostelFromCloud();_changed();
      _msg(kind=='complaint'?'Complaint saved.':'Record saved.');
    }on PostgrestException catch(error){
      _msg('Record could not be saved: ${error.message}');
    }catch(_){_msg('Record could not be saved. Please try again.');}
  }

  Future<void> _updateComplaintStatus(Map<String,dynamic> record,String value) async {
    if(record['id']==null)return;
    final status=value=='In Progress'?'in_progress':value.toLowerCase();
    try{
      await Supabase.instance.client.from('maintenance_requests').update({
        'status':status,'updated_at':DateTime.now().toIso8601String(),
      }).eq('id',record['id']).eq('property_id',_propertyId);
      await _syncHostelFromCloud();_changed();
    }on PostgrestException catch(error){
      _msg('Status could not be updated: ${error.message}');
    }catch(_){_msg('Status could not be updated.');}
  }

  @override Widget build(BuildContext context){
    final pages=[_home(),_roomsPage(),_residentsPage(),_paymentsPage(),_profilePage()];
    return Scaffold(backgroundColor:_bg,body:_loading?const Center(child:CircularProgressIndicator(color:_o)):
      SafeArea(child:pages[_tab]),
      bottomNavigationBar:NavigationBar(backgroundColor:Colors.white,indicatorColor:const Color(0xFFFFE5D2),
        selectedIndex:_tab,onDestinationSelected:(v)=>setState(()=>_tab=v),
        destinations:const [
          NavigationDestination(icon:Icon(Icons.grid_view_rounded),label:'Home'),
          NavigationDestination(icon:Icon(Icons.bed_outlined),label:'Rooms'),
          NavigationDestination(icon:Icon(Icons.people_alt_outlined),label:'Residents'),
          NavigationDestination(icon:Icon(Icons.payments_outlined),label:'Payments'),
          NavigationDestination(icon:Icon(Icons.person_outline),label:'Profile'),
        ]));
  }
  Widget _home()=>ListView(padding:const EdgeInsets.fromLTRB(18,16,18,28),children:[
    Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      const Text('NOOK HOSTEL',style:TextStyle(color:_o,fontSize:10,letterSpacing:1.7,fontWeight:FontWeight.w900)),
      Text(_name,style:const TextStyle(color:_ink,fontSize:24,fontWeight:FontWeight.w900)),
      if(_city.isNotEmpty)Text(_city,style:const TextStyle(color:_muted,fontSize:12)),
    ])),IconButton(onPressed:()=>_utility('notice'),icon:const Icon(Icons.notifications_none)),
      CircleAvatar(backgroundColor:const Color(0xFFFFE5D2),child:IconButton(onPressed:_profile,icon:const Icon(Icons.person_outline,color:_ink)))]),
    const SizedBox(height:18),
    Container(padding:const EdgeInsets.all(19),decoration:BoxDecoration(color:_ink,borderRadius:BorderRadius.circular(22)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('BED OCCUPANCY',style:TextStyle(color:Color(0xFFFFC49E),fontSize:10,letterSpacing:1.5,fontWeight:FontWeight.w800)),
        const SizedBox(height:12),Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
          Text('${_occupied}',style:const TextStyle(color:Colors.white,fontSize:40,fontWeight:FontWeight.w900)),
          Text(' / ${_beds} beds occupied',style:const TextStyle(color:Color(0xFFE7D9CE),fontSize:12)),
          const Spacer(),Text(_beds==0?'—':'${(_occupied*100/_beds).round()}%',style:const TextStyle(color:Color(0xFFFFC49E),fontWeight:FontWeight.w900,fontSize:19)),
        ]),
        const SizedBox(height:12),ClipRRect(borderRadius:BorderRadius.circular(20),child:LinearProgressIndicator(
          minHeight:8,value:_beds==0?0:_occupied/_beds,backgroundColor:Colors.white24,color:_o)),
        const SizedBox(height:8),Text('${_vacant} vacant beds • ${residents.where((r)=>r['status']=='Active').length} active residents',
          style:const TextStyle(color:Color(0xFFE7D9CE),fontSize:11)),
      ])),
    if(_propertyId.isEmpty) _operation('Set up your hostel','Create the hostel property, rooms and bed inventory',Icons.apartment_outlined,_createHostel),
    const SizedBox(height:16),Wrap(spacing:10,runSpacing:10,children:[
      _metric('Rooms','${rooms.length}',Icons.meeting_room_outlined),
      _metric('Occupied beds','${_occupied}',Icons.bed),
      _metric('Vacant beds','${_vacant}',Icons.bed_outlined),
      _metric('Pending fees','${fees.where((f)=>f['status']=='Pending').length}',Icons.receipt_long_outlined),
    ]),
    const SizedBox(height:22),const Text('Quick actions',style:TextStyle(color:_ink,fontSize:19,fontWeight:FontWeight.w900)),
    const SizedBox(height:9),Row(children:[
      Expanded(child:_action('Add room',Icons.add_home_work_outlined,_addRoom)),
      const SizedBox(width:8),Expanded(child:_action('Admit resident',Icons.person_add_alt_1,_addResident)),
      const SizedBox(width:8),Expanded(child:_action('Create fee',Icons.receipt_long_outlined,_createFee)),
    ]),
    const SizedBox(height:23),const Text('Hostel operations',style:TextStyle(color:_ink,fontSize:19,fontWeight:FontWeight.w900)),
    _operation('Complaints & maintenance','Track and resolve resident issues',Icons.handyman_outlined,()=>_utility('complaint')),
    _operation('Notices','Share updates with hostel residents',Icons.campaign_outlined,()=>_utility('notice')),
    _operation('Staff & warden','Maintain the hostel team directory',Icons.badge_outlined,()=>_utility('staff')),
    _operation('Occupancy report','Room-wise bed availability',Icons.analytics_outlined,()=>setState(()=>_tab=1)),
    const SizedBox(height:12),const Text('Hostel property, rooms, beds and billing are linked to NOOK cloud data',
      textAlign:TextAlign.center,style:TextStyle(color:_muted,fontSize:10)),
  ]);
  Widget _metric(String title,String value,IconData icon)=>SizedBox(width:(MediaQuery.sizeOf(context).width-46)/2,
    child:Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white,
      borderRadius:BorderRadius.circular(17),border:Border.all(color:_line)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Icon(icon,color:_o),const SizedBox(height:8),Text(value,style:const TextStyle(color:_ink,fontSize:24,fontWeight:FontWeight.w900)),
        Text(title,style:const TextStyle(color:_muted,fontSize:11)),
      ])));
  Widget _action(String title,IconData icon,VoidCallback fn)=>InkWell(onTap:fn,borderRadius:BorderRadius.circular(14),
    child:Container(padding:const EdgeInsets.symmetric(vertical:13,horizontal:5),decoration:BoxDecoration(
      color:Colors.white,borderRadius:BorderRadius.circular(14),border:Border.all(color:_line)),
      child:Column(children:[Icon(icon,color:_o),const SizedBox(height:6),Text(title,textAlign:TextAlign.center,
        style:const TextStyle(color:_ink,fontWeight:FontWeight.w800,fontSize:10))])));
  Widget _operation(String title,String sub,IconData icon,VoidCallback fn)=>Card(color:Colors.white,
    child:ListTile(onTap:fn,leading:CircleAvatar(backgroundColor:const Color(0xFFFFF0E5),child:Icon(icon,color:_o)),
      title:Text(title,style:const TextStyle(color:_ink,fontWeight:FontWeight.w800)),
      subtitle:Text(sub,style:const TextStyle(color:_muted,fontSize:11)),trailing:const Icon(Icons.chevron_right)));
  Widget _roomsPage()=>ListView(padding:const EdgeInsets.all(18),children:[
    Row(children:[const Expanded(child:Text('Rooms & beds',style:TextStyle(color:_ink,fontSize:25,fontWeight:FontWeight.w900))),
      FilledButton.icon(onPressed:_addRoom,style:FilledButton.styleFrom(backgroundColor:_o),
        icon:const Icon(Icons.add,size:18),label:const Text('Add room'))]),
    const SizedBox(height:5),Text('${_beds} total • ${_occupied} occupied • ${_vacant} vacant',style:const TextStyle(color:_muted,fontSize:12)),
    const SizedBox(height:14),
    if(rooms.isEmpty)_empty('No rooms added','Create a room and set its bed capacity.',_addRoom),
    ...rooms.map((r){final bs=r['beds'] as List;return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('${r['name']}',style:const TextStyle(color:_ink,fontWeight:FontWeight.w900,fontSize:16)),
        Text('${r['floor']} • ₹${(r['rent'] as num).toStringAsFixed(0)} / bed',style:const TextStyle(color:_muted,fontSize:11)),
        const SizedBox(height:12),Wrap(spacing:8,runSpacing:8,children:bs.map<Widget>((raw){
          final b=raw as Map;final s=b['status'].toString();
          final c=s=='Occupied'?_o:s=='Reserved'?const Color(0xFFB7791F):s=='Under Maintenance'?const Color(0xFFB5473C):const Color(0xFF287A55);
          return InkWell(onTap:()=>_bedAction(r,b),borderRadius:BorderRadius.circular(12),
            child:Container(padding:const EdgeInsets.all(9),decoration:BoxDecoration(color:c.withValues(alpha:.09),
              border:Border.all(color:c.withValues(alpha:.35)),borderRadius:BorderRadius.circular(12)),
              child:Column(children:[Icon(Icons.bed_outlined,color:c,size:18),Text('${b['label']}',style:TextStyle(color:c,fontWeight:FontWeight.w800,fontSize:10)),
                Text(s,style:TextStyle(color:c,fontSize:8))])));
        }).toList()),
      ])));}),
    const SizedBox(height:12),const Wrap(spacing:12,runSpacing:8,children:[
      _Legend(color:Color(0xFF287A55),text:'Vacant'),_Legend(color:_o,text:'Occupied'),
      _Legend(color:Color(0xFFB7791F),text:'Reserved'),_Legend(color:Color(0xFFB5473C),text:'Under Maintenance'),
    ]),
  ]);
  Widget _residentsPage()=>ListView(padding:const EdgeInsets.all(18),children:[
    Row(children:[const Expanded(child:Text('Residents',style:TextStyle(color:_ink,fontSize:25,fontWeight:FontWeight.w900))),
      FilledButton.icon(onPressed:_addResident,style:FilledButton.styleFrom(backgroundColor:_o),
        icon:const Icon(Icons.person_add_alt_1,size:17),label:const Text('Admit'))]),
    const SizedBox(height:6),Text('${residents.where((r)=>r['status']=='Active').length} active • ${residents.where((r)=>r['status']!='Active').length} past residents',
      style:const TextStyle(color:_muted,fontSize:12)),const SizedBox(height:14),
    if(residents.isEmpty)_empty('No residents yet','Admit a resident and allocate a vacant bed.',_addResident),
    ...residents.map((r)=>Card(color:Colors.white,child:ListTile(
      leading:CircleAvatar(backgroundColor:const Color(0xFFFFE5D2),child:Text(r['name'].toString().substring(0,1).toUpperCase(),
        style:const TextStyle(color:_o,fontWeight:FontWeight.w900))),
      title:Text('${r['name']}',style:const TextStyle(color:_ink,fontWeight:FontWeight.w800)),
      subtitle:Text('${r['room']} • ${r['bed']}\\n${r['phone']} • ${r['status']}',style:const TextStyle(color:_muted,fontSize:11,height:1.5)),
      isThreeLine:true,trailing:r['status']=='Active'?PopupMenuButton<String>(
        onSelected:(v){if(v=='checkout')_checkout(r);},itemBuilder:(_)=>const [PopupMenuItem(value:'checkout',child:Text('Check out'))]):null,
    ))),
  ]);
  Widget _paymentsPage()=>ListView(padding:const EdgeInsets.all(18),children:[
    Row(children:[const Expanded(child:Text('Hostel payments',style:TextStyle(color:_ink,fontSize:25,fontWeight:FontWeight.w900))),
      FilledButton.icon(onPressed:_createFee,style:FilledButton.styleFrom(backgroundColor:_o),
        icon:const Icon(Icons.add,size:18),label:const Text('Create fee'))]),
    const SizedBox(height:12),Container(padding:const EdgeInsets.all(15),decoration:BoxDecoration(
      color:const Color(0xFFFFEBDD),borderRadius:BorderRadius.circular(17)),
      child:Row(children:[const Expanded(child:Text('Pending collection',style:TextStyle(color:_muted,fontWeight:FontWeight.w700))),
        Text('₹${_pending.toStringAsFixed(0)}',style:const TextStyle(color:_ink,fontSize:24,fontWeight:FontWeight.w900))])),
    const SizedBox(height:14),if(fees.isEmpty)_empty('No fee records','Create a fee for an active resident.',_createFee),
    ...fees.map((f)=>Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),child:Column(children:[
      Row(children:[Expanded(child:Text('${f['resident']}',style:const TextStyle(color:_ink,fontWeight:FontWeight.w900))),
        _pill('${f['status']}')]),
      Align(alignment:Alignment.centerLeft,child:Text('${f['unit']} • ${f['month']}',style:const TextStyle(color:_muted,fontSize:11))),
      _feeLine('Hostel fee',f['hostel']),_feeLine('Electricity',f['electricity']),_feeLine('Mess charges',f['mess']),
      const Divider(),Row(children:[const Expanded(child:Text('Total',style:TextStyle(fontWeight:FontWeight.w900))),
        Text('₹${(f['total'] as num).toStringAsFixed(2)}',style:const TextStyle(color:_ink,fontWeight:FontWeight.w900,fontSize:17))]),
      if(f['status']=='Pending'||f['status']=='Partially Paid')Align(alignment:Alignment.centerRight,child:TextButton.icon(
        onPressed:()=>_markPaid(f),icon:const Icon(Icons.check_circle_outline),label:const Text('Mark received'),
        style:TextButton.styleFrom(foregroundColor:_o))),
    ])))),
    const SizedBox(height:8),const Text('Outstanding amounts exclude verified receipts. Payment gateway is not connected.',style:TextStyle(color:_muted,fontSize:10)),
  ]);
  Widget _feeLine(String label,dynamic amount)=>Padding(padding:const EdgeInsets.only(top:5),
    child:Row(children:[Expanded(child:Text(label,style:const TextStyle(color:_muted,fontSize:12))),
      Text('₹${(amount as num).toStringAsFixed(2)}',style:const TextStyle(color:_ink,fontSize:12,fontWeight:FontWeight.w600))]));
  Widget _profilePage()=>ListView(padding:const EdgeInsets.all(18),children:[
    const Text('Hostel profile',style:TextStyle(color:_ink,fontSize:25,fontWeight:FontWeight.w900)),
    const SizedBox(height:6),const Text('Your separate hostel owner workspace.',style:TextStyle(color:_muted,fontSize:12)),
    const SizedBox(height:16),Card(color:Colors.white,child:ListTile(
      leading:const CircleAvatar(backgroundColor:Color(0xFFFFF0E5),child:Icon(Icons.apartment,color:_o)),
      title:Text(_name,style:const TextStyle(fontWeight:FontWeight.w900)),
      subtitle:Text(_city.isEmpty?'City not added':_city),trailing:const Icon(Icons.edit_outlined),onTap:_profile)),
    _operation('Resident joining requests','Approve or reject resident applications',Icons.person_add_alt_1,_openJoinRequests),
    _operation('NOOK Intelligence','Live occupancy, collection and maintenance insights',Icons.insights_outlined,()=>_utility('intelligence')),
    _operation('Staff & warden','Maintain staff contact details',Icons.badge_outlined,()=>_utility('staff')),
    _operation('Notices','Create hostel notices',Icons.campaign_outlined,()=>_utility('notice')),
    _operation('Complaints','Track maintenance issues',Icons.handyman_outlined,()=>_utility('complaint')),
    if(_propertyId.isEmpty) _operation('Create hostel property','Generate room inventory and a secure resident joining code',Icons.add_business_outlined,_createHostel),
    if(_propertyId.isNotEmpty) Text('Connected property ID: '+_propertyId,style:const TextStyle(color:_muted,fontSize:10)),
    const SizedBox(height:12),const Text('Hostel property is connected to Supabase. Other hostel records are being migrated from local preview to cloud storage.',
      style:TextStyle(color:_muted,fontSize:11,height:1.5)),
  ]);
  Widget _empty(String title,String sub,VoidCallback action)=>Container(padding:const EdgeInsets.all(22),
    decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(18),border:Border.all(color:_line)),
    child:Column(children:[const Icon(Icons.apartment_outlined,color:_o,size:34),const SizedBox(height:8),
      Text(title,style:const TextStyle(color:_ink,fontWeight:FontWeight.w900)),const SizedBox(height:4),
      Text(sub,textAlign:TextAlign.center,style:const TextStyle(color:_muted,fontSize:12)),
      const SizedBox(height:10),OutlinedButton(onPressed:action,child:const Text('Get started'))]));
  Widget _pill(String s)=>Container(padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
    decoration:BoxDecoration(color:(s=='Paid'?const Color(0xFF287A55):_o).withValues(alpha:.1),borderRadius:BorderRadius.circular(20)),
    child:Text(s,style:TextStyle(color:s=='Paid'?const Color(0xFF287A55):_o,fontSize:10,fontWeight:FontWeight.w800)));
  static String _month(DateTime d)=>const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][d.month-1];
}

Widget _field(TextEditingController c,String label,{bool numeric=false})=>Padding(padding:const EdgeInsets.only(bottom:10),
  child:TextFormField(controller:c,keyboardType:numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
    validator:(v){if(v==null||v.trim().isEmpty)return 'Required';if(numeric){final n=double.tryParse(v.trim());if(n==null||n<0)return 'Enter a valid non-negative number';}return null;},
    decoration:InputDecoration(labelText:label,filled:true,fillColor:const Color(0xFFFFFCFA),
      border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)))));
class _Legend extends StatelessWidget{
  final Color color;final String text;const _Legend({required this.color,required this.text});
  @override Widget build(BuildContext c)=>Row(mainAxisSize:MainAxisSize.min,children:[
    Container(width:9,height:9,decoration:BoxDecoration(color:color,shape:BoxShape.circle)),
    const SizedBox(width:5),Text(text,style:const TextStyle(color:_muted,fontSize:10))]);
}

class _HostelJoinRequestsPage extends StatefulWidget {
  final String propertyId;
  const _HostelJoinRequestsPage({required this.propertyId});
  @override
  State<_HostelJoinRequestsPage> createState()=>_HostelJoinRequestsPageState();
}

class _HostelJoinRequestsPageState extends State<_HostelJoinRequestsPage> {
  bool _loading=true;
  String? _error;
  String _mode='normal_rental';
  List<Map<String,dynamic>> _requests=[];
  List<Map<String,dynamic>> _units=[];
  List<Map<String,dynamic>> _beds=[];

  @override void initState(){super.initState();_load();}
  Future<void> _load() async {
    if(mounted)setState(()=>_loading=true);
    try {
      final response=await Supabase.instance.client.functions.invoke(
        'nook-property-access',
        body:{'action':'list_join_requests','property_id':widget.propertyId},
      );
      if(response.status<200||response.status>=300||response.data is! Map){
        throw Exception('Unable to load requests.');
      }
      final data=Map<String,dynamic>.from(response.data as Map);
      if(mounted)setState((){
        _mode=data['mode']?.toString()??'normal_rental';
        _requests=(data['requests'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _units=(data['units'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _beds=(data['available_beds'] as List? ?? []).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
        _error=null;_loading=false;
      });
    }catch(_){
      if(mounted)setState(()=>_loading=false);
      _error='Requests could not be loaded. Check your connection and refresh.';
    }
  }

  Future<void> _reject(Map<String,dynamic> request) async {
    final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Reject joining request?'),
      content:Text('Reject the request from ' + (request['tenant']?['display_name']?.toString()??'this resident') + '?'),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:Colors.red),
          onPressed:()=>Navigator.pop(c,true),child:const Text('Reject')),
      ],
    ));
    if(yes!=true)return;
    await _submitDecision(request,decision:'reject');
  }

  Future<void> _approve(Map<String,dynamic> request) async {
    if(_units.isEmpty){_toast('Add a room or unit before approving a resident.');return;}
    if(_mode=='hostel_pg'&&_beds.isEmpty){_toast('There are no vacant beds available.');return;}
    String selectedUnit=_units.first['id'].toString();
    if(_mode=='hostel_pg'){
      selectedUnit=_beds.first['room_unit_id'].toString();
    }
    String? selectedBed=_mode=='hostel_pg'?_beds.first['id'].toString():null;
    final rent=TextEditingController(text:(_units.firstWhere((u)=>u['id'].toString()==selectedUnit)['base_rent']??0).toString());
    final deposit=TextEditingController(text:'0');
    final form=GlobalKey<FormState>();
    final result=await showDialog<Map<String,String>>(context:context,
      builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
        title:const Text('Approve & activate resident'),
        content:Form(key:form,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
          DropdownButtonFormField<String>(
            value:selectedUnit,isExpanded:true,decoration:const InputDecoration(labelText:'Room / unit'),
            items:_units.map((u)=>DropdownMenuItem(
              value:u['id'].toString(),child:Text(u['label'].toString()))).toList(),
            onChanged:(v){
              if(v==null)return;
              refresh((){
                selectedUnit=v;
                final unit=_units.firstWhere((u)=>u['id'].toString()==v);
                rent.text=(unit['base_rent']??0).toString();
                if(_mode=='hostel_pg'){
                  final available=_beds.where((b)=>b['room_unit_id'].toString()==v).toList();
                  selectedBed=available.isEmpty?null:available.first['id'].toString();
                }
              });
            },
          ),
          if(_mode=='hostel_pg') DropdownButtonFormField<String>(
            value:selectedBed,isExpanded:true,decoration:const InputDecoration(labelText:'Vacant bed'),
            items:_beds.where((b)=>b['room_unit_id'].toString()==selectedUnit).map((b)=>
              DropdownMenuItem(value:b['id'].toString(),child:Text(b['label'].toString()))).toList(),
            onChanged:(v)=>refresh(()=>selectedBed=v),
          ),
          TextFormField(controller:rent,keyboardType:const TextInputType.numberWithOptions(decimal:true),
            decoration:const InputDecoration(labelText:'Monthly rent / fee (₹)'),
            validator:(v){final n=double.tryParse(v??'');return n==null||n<0?'Enter a valid amount':null;}),
          TextFormField(controller:deposit,keyboardType:const TextInputType.numberWithOptions(decimal:true),
            decoration:const InputDecoration(labelText:'Security deposit (₹)'),
            validator:(v){final n=double.tryParse(v??'');return n==null||n<0?'Enter a valid amount':null;}),
        ]))),
        actions:[
          TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
          FilledButton(style:FilledButton.styleFrom(backgroundColor:_o),
            onPressed:(){
              if(!(form.currentState?.validate()??false))return;
              if(_mode=='hostel_pg'&&selectedBed==null)return;
              Navigator.pop(c,{'unit':selectedUnit,'bed':selectedBed??'',
                'rent':rent.text.trim(),'deposit':deposit.text.trim()});
            },child:const Text('Approve')),
        ],
      )),
    );
    rent.dispose();deposit.dispose();
    if(result==null)return;
    await _submitDecision(request,decision:'approve',unitId:result['unit'],
      bedId:result['bed']!.isEmpty?null:result['bed'],
      rent:double.tryParse(result['rent']!)??0,
      deposit:double.tryParse(result['deposit']!)??0);
  }

  Future<void> _submitDecision(Map<String,dynamic> request,{
    required String decision,String? unitId,String? bedId,double rent=0,double deposit=0,
  }) async {
    try{
      final response=await Supabase.instance.client.functions.invoke('nook-property-access',body:{
        'action':'decide_join_request','request_id':request['id'],
        'decision':decision,'unit_id':unitId,'bed_id':bedId,
        'rent_amount':rent,'security_deposit':deposit,
      });
      if(response.status<200||response.status>=300){
        final data=response.data;
        throw Exception(data is Map?data['error']?.toString():'Request failed');
      }
      _toast(decision=='approve'?'Resident approved and membership activated.':'Joining request rejected.');
      await _load();
    }on FunctionException catch(e){
      _toast('Action failed: ' + e.details.toString());
    }catch(e){
      _toast(e.toString().replaceFirst('Exception: ',''));
    }
  }

  void _toast(String text){
    if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));
  }

  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:_bg,
    appBar:AppBar(backgroundColor:_bg,title:const Text('Resident joining requests'),
      actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh))]),
    body:_loading?const Center(child:CircularProgressIndicator(color:_o)):
      _error!=null?Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
        Text(_error!,style:const TextStyle(color:_muted)),const SizedBox(height:12),
        FilledButton(onPressed:_load,child:const Text('Try again')),
      ])):RefreshIndicator(onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),
        children:[
          Text(_requests.where((r)=>r['status']=='pending').length.toString()+' pending requests',
            style:const TextStyle(color:_ink,fontWeight:FontWeight.w900,fontSize:18)),
          const SizedBox(height:12),
          if(_requests.isEmpty)const Padding(padding:EdgeInsets.all(30),
            child:Text('No joining requests yet.',textAlign:TextAlign.center,
              style:TextStyle(color:_muted))),
          ..._requests.map((r){
            final tenant=Map<String,dynamic>.from(r['tenant'] as Map? ?? {});
            final pending=r['status']=='pending';
            return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),
              child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                Row(children:[
                  Expanded(child:Text(tenant['display_name']?.toString()??'Tenant',
                    style:const TextStyle(color:_ink,fontWeight:FontWeight.w900,fontSize:16))),
                  _status(r['status']?.toString()??'pending'),
                ]),
                const SizedBox(height:6),
                Text(tenant['email']?.toString()??'',style:const TextStyle(color:_muted,fontSize:12)),
                Text(tenant['phone']?.toString()??'',style:const TextStyle(color:_muted,fontSize:12)),
                if((r['message']?.toString()??'').isNotEmpty)
                  Padding(padding:const EdgeInsets.only(top:7),
                    child:Text(r['message'].toString(),style:const TextStyle(color:_ink,fontSize:12))),
                if(pending)Row(children:[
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

class _HostelRecordsPage extends StatelessWidget {
  final String kind;
  final List<Map<String,dynamic>> records;
  final Future<void> Function() onAdd;
  final Future<void> Function(Map<String,dynamic>,String) onStatusChanged;
  const _HostelRecordsPage({
    required this.kind,required this.records,required this.onAdd,required this.onStatusChanged,
  });
  String get _title=>kind=='complaint'?'Complaints & maintenance':kind=='notice'?'Notices':'Staff & warden';
  String get _subtitle=>kind=='complaint'?'Resident issues and maintenance status':
    kind=='notice'?'Updates shared with residents':'Hostel team contact directory';
  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:_bg,
    appBar:AppBar(backgroundColor:_bg,title:Text(_title)),
    floatingActionButton:FloatingActionButton.extended(
      onPressed:onAdd,backgroundColor:_o,foregroundColor:Colors.white,
      icon:const Icon(Icons.add),label:Text(kind=='complaint'?'New issue':kind=='notice'?'New notice':'Add staff')),
    body:ListView(padding:const EdgeInsets.fromLTRB(16,10,16,90),children:[
      Text(_subtitle,style:const TextStyle(color:_muted,fontSize:12)),
      const SizedBox(height:14),
      if(records.isEmpty)const Padding(padding:EdgeInsets.all(26),
        child:Text('No records yet.',textAlign:TextAlign.center,style:TextStyle(color:_muted))),
      ...records.map((r){
        final title=r['title']??r['name']??'Record';
        final body=r['description']??r['role']??r['phone']??'';
        final status=r['status']?.toString()??'';
        return Card(color:Colors.white,child:ListTile(
          leading:CircleAvatar(backgroundColor:const Color(0xFFFFF0E5),
            child:Icon(kind=='complaint'?Icons.handyman_outlined:kind=='notice'?Icons.campaign_outlined:Icons.badge_outlined,color:_o)),
          title:Text(title.toString(),style:const TextStyle(color:_ink,fontWeight:FontWeight.w800)),
          subtitle:Text('${body.toString()}${status.isEmpty ? "" : "\\n$status"}',
            style:const TextStyle(color:_muted,fontSize:11,height:1.5)),
          isThreeLine:true,
          trailing:kind=='complaint'?PopupMenuButton<String>(
            onSelected:(v)=>onStatusChanged(r,v),
            itemBuilder:(_)=>const [
              PopupMenuItem(value:'Open',child:Text('Open')),
              PopupMenuItem(value:'In Progress',child:Text('In progress')),
              PopupMenuItem(value:'Resolved',child:Text('Resolved')),
            ],
          ):null,
        ));
      }),
    ]),
  );
}
