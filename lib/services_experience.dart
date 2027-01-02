import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _svcOrange=Color(0xFFF07832),_svcCream=Color(0xFFFFF8EF),
  _svcInk=Color(0xFF292521),_svcMuted=Color(0xFF81766C),_svcLine=Color(0xFFE8DFD3);

class NookServicesScreen extends StatefulWidget {
  final VoidCallback? onAuthRequired;
  const NookServicesScreen({super.key,this.onAuthRequired});
  @override State<NookServicesScreen> createState()=>_NookServicesScreenState();
}
class _NookServicesScreenState extends State<NookServicesScreen>{
  bool _loading=true,_creating=false;
  String _query='',_category='All',_tab='Explore';
  String? _error;
  List<Map<String,dynamic>> _services=[],_bookings=[];
  Map<String,dynamic>? _provider;
  static const _categories={
    'electrician':'Electrician','plumber':'Plumber','carpenter':'Carpenter',
    'cleaning':'Cleaning','painting':'Painting','ac_repair':'AC repair',
    'appliance_repair':'Appliance repair','general_maintenance':'General maintenance',
  };
  @override void initState(){super.initState();_load();}
  Future<void> _load()async{
    if(mounted)setState(()=>_loading=true);
    try{
      final db=Supabase.instance.client;
      final rows=await db.from('service_catalog')
        .select('id,name,category,description,base_price,pricing_unit,provider_id,service_providers!inner(id,business_name,city,biography)')
        .eq('is_active',true).order('created_at',ascending:false);
      final services=(rows as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
      final user=db.auth.currentUser;
      Map<String,dynamic>? provider;
      List<Map<String,dynamic>> bookings=[];
      if(user!=null){
        final p=await db.from('service_providers').select('id,business_name,verification_status,status')
          .eq('user_id',user.id).maybeSingle();
        if(p!=null)provider=Map<String,dynamic>.from(p);
        final b=await db.from('service_bookings').select('id,service_id,status,requested_at,service_address,issue_detail,quoted_amount,provider_note')
          .order('created_at',ascending:false).limit(100);
        bookings=(b as List).map((x)=>Map<String,dynamic>.from(x as Map)).toList();
      }
      if(mounted)setState(()=>{_services=services,_provider=provider,_bookings=bookings,_error=null,_loading=false});
    }catch(_){
      if(mounted)setState(()=>{_error='Services could not be loaded. Refresh and try again.',_loading=false});
    }
  }
  List<Map<String,dynamic>> get _filtered=>_services.where((s){
    final p=s['service_providers'] is Map?Map<String,dynamic>.from(s['service_providers'] as Map):<String,dynamic>{};
    final text='${s['name']} ${s['description']} ${s['category']} ${p['business_name']} ${p['city']}'.toLowerCase();
    return (_category=='All'||s['category']==_category)&&(_query.isEmpty||text.contains(_query.toLowerCase()));
  }).toList();
  void _needLogin(){
    showDialog<void>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Sign in to continue'),
      content:const Text('Bookings and provider registration need a signed-in NOOK account.'),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Close')),
        FilledButton(onPressed:(){Navigator.pop(c);widget.onAuthRequired?.call();},
          style:FilledButton.styleFrom(backgroundColor:_svcOrange),child:const Text('Sign in'))]));
  }
  Future<void> _book(Map<String,dynamic> service)async{
    if(Supabase.instance.client.auth.currentUser==null){_needLogin();return;}
    final address=TextEditingController(),issue=TextEditingController();
    final key=GlobalKey<FormState>();
    final result=await showDialog<List<String>>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Book a service'),
      content:Form(key:key,child:Column(mainAxisSize:MainAxisSize.min,children:[
        TextFormField(controller:address,decoration:const InputDecoration(labelText:'Service address'),
          validator:(v)=>v==null||v.trim().length<6?'Enter the full service address':null),
        TextFormField(controller:issue,maxLines:3,decoration:const InputDecoration(labelText:'Describe the issue'),
          validator:(v)=>v==null||v.trim().length<5?'Describe what needs to be done':null),
      ])),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_svcOrange),onPressed:(){
          if(key.currentState!.validate())Navigator.pop(c,[address.text.trim(),issue.text.trim()]);
        },child:const Text('Continue'))]));
    address.dispose();issue.dispose();
    if(result==null)return;
    final date=await showDatePicker(context:context,firstDate:DateTime.now().add(const Duration(days:1)),
      lastDate:DateTime.now().add(const Duration(days:90)),initialDate:DateTime.now().add(const Duration(days:2)));
    if(date==null)return;
    final time=await showTimePicker(context:context,initialTime:const TimeOfDay(hour:10,minute:0));
    if(time==null)return;
    final at=DateTime(date.year,date.month,date.day,time.hour,time.minute);
    try{
      await Supabase.instance.client.functions.invoke('nook-marketplace',body:{
        'action':'book_service','service_id':service['id'],
        'service_address':result[0],'issue_detail':result[1],'requested_at':at.toIso8601String(),
      });
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content:Text('Service booking request sent. The provider will respond.')));
      await _load();
    }on FunctionException catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Booking failed: ${e.details}')));
    }catch(_){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content:Text('Booking could not be created. Please try again.')));
    }
  }
  Future<void> _providerSetup()async{
    if(Supabase.instance.client.auth.currentUser==null){_needLogin();return;}
    final business=TextEditingController(),city=TextEditingController(),phone=TextEditingController(),bio=TextEditingController();
    final key=GlobalKey<FormState>();
    final result=await showDialog<List<String>>(context:context,builder:(c)=>AlertDialog(
      title:const Text('Create provider profile'),
      content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        _input(business,'Business / provider name'),_input(city,'City'),
        _input(phone,'Contact number'),_input(bio,'About your services',maxLines:3),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_svcOrange),onPressed:(){
          if(key.currentState!.validate())Navigator.pop(c,[business.text.trim(),city.text.trim(),phone.text.trim(),bio.text.trim()]);
        },child:const Text('Submit profile'))]));
    final values=result;
    business.dispose();city.dispose();phone.dispose();bio.dispose();
    if(values==null)return;
    try{
      await Supabase.instance.client.functions.invoke('nook-marketplace',body:{
        'action':'create_provider','business_name':values[0],'city':values[1],
        'phone':values[2],'biography':values[3],
      });
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content:Text('Provider profile submitted. Verification is pending.')));
      await _load();
    }on FunctionException catch(e){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(e.details.toString())));
    }
  }
  Future<void> _addService()async{
    if(_provider==null){await _providerSetup();return;}
    if(_provider!['verification_status']=='suspended'||_provider!['status']=='inactive'){
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('This provider profile is inactive. Contact NOOK support.')));return;
    }
    final name=TextEditingController(),description=TextEditingController(),price=TextEditingController(text:'0');
    String category='electrician',unit='per_visit';
    final key=GlobalKey<FormState>();
    final result=await showDialog<List<String>>(context:context,builder:(c)=>StatefulBuilder(builder:(c,refresh)=>AlertDialog(
      title:const Text('Add a service'),
      content:Form(key:key,child:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[
        _input(name,'Service name'),
        DropdownButtonFormField<String>(value:category,isExpanded:true,decoration:const InputDecoration(labelText:'Category'),
          items:_categories.entries.map((e)=>DropdownMenuItem(value:e.key,child:Text(e.value))).toList(),
          onChanged:(v){if(v!=null)refresh(()=>category=v);}),
        _input(description,'Service description',maxLines:3),
        _input(price,'Starting price (₹)',numeric:true),
        DropdownButtonFormField<String>(value:unit,decoration:const InputDecoration(labelText:'Pricing unit'),
          items:const [
            DropdownMenuItem(value:'per_visit',child:Text('Per visit')),
            DropdownMenuItem(value:'per_hour',child:Text('Per hour')),
            DropdownMenuItem(value:'per_item',child:Text('Per item')),
            DropdownMenuItem(value:'quote',child:Text('Quote after inspection')),
          ],onChanged:(v){if(v!=null)refresh(()=>unit=v);}),
      ]))),
      actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),
        FilledButton(style:FilledButton.styleFrom(backgroundColor:_svcOrange),onPressed:(){
          if(key.currentState!.validate())Navigator.pop(c,[name.text.trim(),category,description.text.trim(),price.text.trim(),unit]);
        },child:const Text('Save service'))])));
    name.dispose();description.dispose();price.dispose();
    if(result==null)return;
    final amount=double.tryParse(result[3])??-1;
    if(amount<0){_toast('Enter a valid price.');return;}
    try{
      await Supabase.instance.client.functions.invoke('nook-marketplace',body:{
        'action':'create_service','name':result[0],'category':result[1],
        'description':result[2],'base_price':amount,'pricing_unit':result[4],
      });
      _toast(_provider!['verification_status']=='verified'
        ?'Service saved.':'Service saved privately; public visibility begins after provider verification.');
      await _load();
    }on FunctionException catch(e){_toast(e.details.toString());}
  }
  void _toast(String s){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(s)));}
  Widget _input(TextEditingController c,String label,{int maxLines=1,bool numeric=false})=>Padding(
    padding:const EdgeInsets.only(bottom:10),child:TextFormField(controller:c,maxLines:maxLines,
      keyboardType:numeric?const TextInputType.numberWithOptions(decimal:true):TextInputType.text,
      validator:(v)=>v==null||v.trim().isEmpty?'Required':null,
      decoration:InputDecoration(labelText:label,border:OutlineInputBorder(borderRadius:BorderRadius.circular(12)))));

  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:_svcCream,
    appBar:AppBar(backgroundColor:_svcCream,title:const Text('NOOK Services'),
      actions:[IconButton(onPressed:_load,icon:const Icon(Icons.refresh))]),
    body:_loading?const Center(child:CircularProgressIndicator(color:_svcOrange)):
      _error!=null?Center(child:Text(_error!,style:const TextStyle(color:_svcMuted))):
      _tab=='Explore'?_explore():_tab=='Bookings'?_bookingsPage():_providerPage(),
    bottomNavigationBar:NavigationBar(
      backgroundColor:Colors.white,selectedIndex:['Explore','Bookings','Provider'].indexOf(_tab),
      onDestinationSelected:(i)=>setState(()=>_tab=['Explore','Bookings','Provider'][i]),
      destinations:const [
        NavigationDestination(icon:Icon(Icons.search),label:'Explore'),
        NavigationDestination(icon:Icon(Icons.event_note),label:'Bookings'),
        NavigationDestination(icon:Icon(Icons.storefront_outlined),label:'Provider'),
      ]),
  );
  Widget _explore()=>ListView(padding:const EdgeInsets.all(16),children:[
    Container(padding:const EdgeInsets.all(19),decoration:BoxDecoration(color:_svcInk,borderRadius:BorderRadius.circular(22)),
      child:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text('HOME SERVICES, MADE SIMPLE',style:TextStyle(color:Color(0xFFFFC49E),fontSize:10,letterSpacing:1.5,fontWeight:FontWeight.w900)),
        SizedBox(height:9),Text('Trusted help for\\neveryday spaces.',style:TextStyle(color:Colors.white,fontSize:25,fontWeight:FontWeight.w900)),
        SizedBox(height:7),Text('Only NOOK-verified service providers appear here.',style:TextStyle(color:Color(0xFFE8DFD3),fontSize:11)),
      ])),
    const SizedBox(height:14),
    TextField(onChanged:(v)=>setState(()=>_query=v),decoration:const InputDecoration(
      prefixIcon:Icon(Icons.search,color:_svcOrange),hintText:'Search service or provider',
      filled:true,fillColor:Colors.white)),
    const SizedBox(height:12),
    SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
      ChoiceChip(label:const Text('All'),selected:_category=='All',onSelected:(_)=>setState(()=>_category='All')),
      ..._categories.entries.map((e)=>Padding(padding:const EdgeInsets.only(left:6),
        child:ChoiceChip(label:Text(e.value),selected:_category==e.key,onSelected:(_)=>setState(()=>_category=e.key)))),
    ])),
    const SizedBox(height:10),Text('${_filtered.length} available services',
      style:const TextStyle(color:_svcInk,fontSize:17,fontWeight:FontWeight.w900)),
    if(_filtered.isEmpty)const Padding(padding:EdgeInsets.all(26),
      child:Text('No verified services in this category yet.',textAlign:TextAlign.center,style:TextStyle(color:_svcMuted))),
    ..._filtered.map((s){
      final provider=s['service_providers'] is Map?Map<String,dynamic>.from(s['service_providers'] as Map):<String,dynamic>{};
      final label=_categories[s['category']]??s['category'].toString();
      final price=(s['base_price'] as num?)?.toDouble()??0;
      return Card(color:Colors.white,child:Padding(padding:const EdgeInsets.all(14),
        child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[
            const CircleAvatar(backgroundColor:Color(0xFFFFF0E5),child:Icon(Icons.handyman_outlined,color:_svcOrange)),
            const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(s['name']?.toString()??'Service',style:const TextStyle(color:_svcInk,fontWeight:FontWeight.w900)),
              Text(provider['business_name']?.toString()??'NOOK provider',style:const TextStyle(color:_svcMuted,fontSize:11)),
            ])),
            const Icon(Icons.verified_rounded,color:Color(0xFF287A55),size:18),
          ]),
          const SizedBox(height:7),
          Text(label+' • '+(provider['city']?.toString()??''),style:const TextStyle(color:_svcMuted,fontSize:10)),
          const SizedBox(height:5),Text(s['description']?.toString()??'',
            style:const TextStyle(color:_svcInk,fontSize:12)),
          const SizedBox(height:10),
          Row(children:[
            Expanded(child:Text(price>0?'From ₹${price.toStringAsFixed(0)}':'Price on request',
              style:const TextStyle(color:_svcInk,fontWeight:FontWeight.w900))),
            FilledButton(onPressed:()=>_book(s),style:FilledButton.styleFrom(backgroundColor:_svcOrange),
              child:const Text('Book service')),
          ]),
        ])));
    }),
  ]);
  Widget _bookingsPage()=>ListView(padding:const EdgeInsets.all(16),children:[
    const Text('My bookings',style:TextStyle(color:_svcInk,fontSize:21,fontWeight:FontWeight.w900)),
    const SizedBox(height:10),
    if(Supabase.instance.client.auth.currentUser==null)
      const Text('Sign in to see your service requests.',style:TextStyle(color:_svcMuted)),
    if(_bookings.isEmpty&&Supabase.instance.client.auth.currentUser!=null)
      const Text('No bookings yet.',style:TextStyle(color:_svcMuted)),
    ..._bookings.map((b)=>Card(color:Colors.white,child:ListTile(
      leading:const Icon(Icons.handyman_outlined,color:_svcOrange),
      title:Text(b['issue_detail']?.toString()??'Service request',style:const TextStyle(fontWeight:FontWeight.w800)),
      subtitle:Text('${b['status']} • ${b['service_address']}',
        style:const TextStyle(color:_svcMuted,fontSize:11)),
      trailing:b['status']=='requested'?TextButton(onPressed:()=>_cancelBooking(b),child:const Text('Cancel')):null,
    ))),
  ]);
  Future<void> _cancelBooking(Map<String,dynamic> b)async{
    try{
      await Supabase.instance.client.functions.invoke('nook-marketplace',
        body:{'action':'update_booking','booking_id':b['id'],'status':'cancelled'});
      await _load();
    }on FunctionException catch(e){_toast(e.details.toString());}
  }
  Widget _providerPage()=>ListView(padding:const EdgeInsets.all(16),children:[
    const Text('Provider workspace',style:TextStyle(color:_svcInk,fontSize:21,fontWeight:FontWeight.w900)),
    const SizedBox(height:8),
    if(_provider==null)...[
      const Text('Offer property services on NOOK. Submit your business profile for verification.',style:TextStyle(color:_svcMuted,fontSize:12)),
      const SizedBox(height:13),
      FilledButton.icon(onPressed:_providerSetup,style:FilledButton.styleFrom(backgroundColor:_svcOrange),
        icon:const Icon(Icons.storefront_outlined),label:const Text('Register as a provider')),
    ]else...[
      Card(color:Colors.white,child:ListTile(
        leading:const CircleAvatar(backgroundColor:Color(0xFFFFF0E5),child:Icon(Icons.storefront,color:_svcOrange)),
        title:Text(_provider!['business_name'].toString(),style:const TextStyle(fontWeight:FontWeight.w900)),
        subtitle:Text('Verification: ${_provider!['verification_status']}'),
      )),
      if(_provider!['verification_status']=='pending')
        const Text('Your provider profile is under NOOK review. Services stay hidden until verification.',style:TextStyle(color:_svcMuted,fontSize:12)),
      const SizedBox(height:10),
      OutlinedButton.icon(onPressed:_addService,icon:const Icon(Icons.add),label:const Text('Add a service')),
    ],
    const SizedBox(height:18),
    const Text('Verification protects customers. Do not advertise licenses, certifications or insurance you do not hold.',
      style:TextStyle(color:_svcMuted,fontSize:11)),
  ]);
}
