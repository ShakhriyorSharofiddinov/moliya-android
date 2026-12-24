import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MoliyaApp());
}

const green = Color(0xFF48F36A);
const bg = Color(0xFF080B0A);
const panel = Color(0xFF151A18);
const muted = Color(0xFF9AA59F);

class Entry {
  Entry({required this.id, required this.title, required this.amount, required this.category,
    required this.date, required this.isIncome, this.note = ''});
  final String id, title, category, note;
  final int amount;
  final DateTime date;
  final bool isIncome;
  Map<String, dynamic> toJson() => {'id':id,'title':title,'amount':amount,'category':category,
    'date':date.toIso8601String(),'isIncome':isIncome,'note':note};
  factory Entry.fromJson(Map<String,dynamic> j) => Entry(id:j['id'],title:j['title'],amount:j['amount'],
    category:j['category'],date:DateTime.parse(j['date']),isIncome:j['isIncome'],note:j['note'] ?? '');
}

class MoliyaApp extends StatelessWidget {
  const MoliyaApp({super.key});
  @override Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner:false, title:'Moliya', theme:ThemeData.dark(useMaterial3:true).copyWith(
      scaffoldBackgroundColor:bg, colorScheme:const ColorScheme.dark(primary:green, surface:panel),
      textTheme:ThemeData.dark().textTheme.apply(bodyColor:Colors.white,displayColor:Colors.white)),
    home:const MainScreen());
}

class MainScreen extends StatefulWidget { const MainScreen({super.key}); @override State<MainScreen> createState()=>_MainScreenState(); }
class _MainScreenState extends State<MainScreen> {
  int tab=0; List<Entry> entries=[]; bool loaded=false;
  final money=NumberFormat('#,##0','uz_UZ');
  int get income=>entries.where((e)=>e.isIncome).fold(0,(s,e)=>s+e.amount);
  int get expenses=>entries.where((e)=>!e.isIncome).fold(0,(s,e)=>s+e.amount);
  int get balance=>income-expenses;
  String fmt(int n)=>'${money.format(n)} so‘m';
  @override void initState(){super.initState();_load();}
  Future<void> _load() async { final p=await SharedPreferences.getInstance(); final raw=p.getString('entries') ?? '[]';
    final list=(jsonDecode(raw) as List).map((e)=>Entry.fromJson(Map<String,dynamic>.from(e))).toList();
    if(mounted)setState((){entries=list;loaded=true;}); }
  Future<void> _save() async {final p=await SharedPreferences.getInstance();await p.setString('entries',jsonEncode(entries.map((e)=>e.toJson()).toList()));}
  Future<void> _add(bool isIncome) async { final result=await showModalBottomSheet<Entry>(context:context,isScrollControlled:true,
    backgroundColor:panel,builder:(_)=>EntrySheet(isIncome:isIncome));
    if(result!=null){setState(()=>entries.insert(0,result));await _save();}}
  Future<void> _delete(Entry e) async {setState(()=>entries.removeWhere((x)=>x.id==e.id));await _save();}
  @override Widget build(BuildContext context){ if(!loaded)return const Scaffold(body:Center(child:CircularProgressIndicator(color:green)));
    final pages=[_home(),_history(),_stats(),_profile()];
    return Scaffold(body:SafeArea(child:pages[tab]),bottomNavigationBar:NavigationBar(backgroundColor:const Color(0xFF151A18),
      indicatorColor:green.withOpacity(.18),selectedIndex:tab,onDestinationSelected:(v)=>setState(()=>tab=v),
      destinations:const [NavigationDestination(icon:Icon(Icons.home_outlined),selectedIcon:Icon(Icons.home,color:green),label:'Bosh sahifa'),
        NavigationDestination(icon:Icon(Icons.receipt_long_outlined),label:'Tarix'),NavigationDestination(icon:Icon(Icons.bar_chart),label:'Statistika'),
        NavigationDestination(icon:Icon(Icons.person_outline),label:'Profil')])); }
  Widget _home()=>ListView(padding:const EdgeInsets.all(18),children:[
    Row(children:[const Expanded(child:Text('Moliya',style:TextStyle(fontSize:28,fontWeight:FontWeight.w800))),IconButton(onPressed:()=>setState(()=>tab=3),icon:const Icon(Icons.settings_outlined))]),
    const Text('Xarajatlaringizni nazorat qiling',style:TextStyle(color:muted)),const SizedBox(height:18),
    Container(padding:const EdgeInsets.all(22),decoration:BoxDecoration(gradient:const LinearGradient(colors:[Color(0xFF0D7130),Color(0xFF20D94C)]),borderRadius:BorderRadius.circular(25)),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Text('Jami qoldiq',style:TextStyle(color:Colors.white70)),const SizedBox(height:8),
        Text(fmt(balance),style:const TextStyle(fontSize:30,fontWeight:FontWeight.w900)),const SizedBox(height:18),
        Row(children:[_mini('Daromad',income,Icons.south_west),const SizedBox(width:22),_mini('Xarajat',expenses,Icons.north_east)])])),
    const SizedBox(height:24),const Text('Tezkor amallar',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold)),const SizedBox(height:12),
    Row(children:[Expanded(child:_action('Daromad qo‘shish',Icons.add_circle,green,()=>_add(true))),const SizedBox(width:10),Expanded(child:_action('Xarajat qo‘shish',Icons.remove_circle,Colors.redAccent,()=>_add(false)))]),
    const SizedBox(height:24),Row(children:[const Expanded(child:Text('So‘nggi operatsiyalar',style:TextStyle(fontSize:19,fontWeight:FontWeight.bold))),TextButton(onPressed:()=>setState(()=>tab=1),child:const Text('Barchasi'))]),
    if(entries.isEmpty)_empty('Hozircha operatsiyalar yo‘q') else ...entries.take(5).map(_entryTile),
  ]);
  Widget _mini(String label,int value,IconData icon)=>Expanded(child:Row(children:[Icon(icon,size:18,color:Colors.white70),const SizedBox(width:7),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(color:Colors.white70)),Text(fmt(value),maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontWeight:FontWeight.bold))]))]));
  Widget _action(String title,IconData icon,Color color,VoidCallback tap)=>InkWell(onTap:tap,borderRadius:BorderRadius.circular(16),child:Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white10)),child:Row(children:[Icon(icon,color:color),const SizedBox(width:9),Expanded(child:Text(title,style:const TextStyle(fontWeight:FontWeight.w600),maxLines:2))])));
  Widget _history()=>Column(children:[const Padding(padding:EdgeInsets.fromLTRB(18,20,18,12),child:Align(alignment:Alignment.centerLeft,child:Text('Operatsiyalar tarixi',style:TextStyle(fontSize:25,fontWeight:FontWeight.bold)))),
    Expanded(child:entries.isEmpty?_empty('Hali yozuvlar mavjud emas'):ListView(padding:const EdgeInsets.symmetric(horizontal:16),children:entries.map(_entryTile).toList()))]);
  Widget _entryTile(Entry e)=>Dismissible(key:ValueKey(e.id),direction:DismissDirection.endToStart,background:Container(alignment:Alignment.centerRight,padding:const EdgeInsets.only(right:22),margin:const EdgeInsets.only(bottom:9),decoration:BoxDecoration(color:Colors.red.withOpacity(.2),borderRadius:BorderRadius.circular(16)),child:const Icon(Icons.delete,color:Colors.red)),onDismissed:(_)=>_delete(e),child:Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(16),border:Border.all(color:Colors.white.withOpacity(.05))),child:Row(children:[CircleAvatar(backgroundColor:(e.isIncome?green:Colors.redAccent).withOpacity(.15),child:Icon(_catIcon(e.category),color:e.isIncome?green:Colors.redAccent)),const SizedBox(width:12),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(e.title,style:const TextStyle(fontWeight:FontWeight.w700)),Text('${e.category} • ${DateFormat('dd.MM.yyyy, HH:mm').format(e.date)}',style:const TextStyle(color:muted,fontSize:12))])),Text('${e.isIncome?'+':'−'} ${fmt(e.amount)}',style:TextStyle(color:e.isIncome?green:Colors.redAccent,fontWeight:FontWeight.bold))])));
  Widget _stats()=>ListView(padding:const EdgeInsets.all(18),children:[const Text('Statistika',style:TextStyle(fontSize:27,fontWeight:FontWeight.bold)),const SizedBox(height:18),_statCard('Jami daromad',income,green),_statCard('Jami xarajat',expenses,Colors.redAccent),_statCard('Joriy qoldiq',balance,Colors.lightBlueAccent),const SizedBox(height:18),const Text('Kategoriyalar bo‘yicha xarajatlar',style:TextStyle(fontSize:18,fontWeight:FontWeight.bold)),const SizedBox(height:12),..._categoryTotals()]);
  Widget _statCard(String title,int value,Color c)=>Container(margin:const EdgeInsets.only(bottom:10),padding:const EdgeInsets.all(18),decoration:BoxDecoration(color:panel,borderRadius:BorderRadius.circular(17)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:const TextStyle(color:muted)),const SizedBox(height:7),Text(fmt(value),style:TextStyle(fontSize:23,fontWeight:FontWeight.bold,color:c))]));
  List<Widget> _categoryTotals(){final map=<String,int>{};for(final e in entries.where((x)=>!x.isIncome)){map[e.category]=(map[e.category]??0)+e.amount;}if(map.isEmpty)return [_empty('Xarajatlar kiritilgach statistika ko‘rinadi')];return map.entries.map((x)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Column(children:[Row(children:[Expanded(child:Text(x.key)),Text(fmt(x.value),style:const TextStyle(fontWeight:FontWeight.bold))]),const SizedBox(height:7),ClipRRect(borderRadius:BorderRadius.circular(8),child:LinearProgressIndicator(value:expenses==0?0:x.value/expenses,minHeight:8,backgroundColor:Colors.white10,color:green))]))).toList();}
  Widget _profile()=>ListView(padding:const EdgeInsets.all(20),children:[const Text('Profil va sozlamalar',style:TextStyle(fontSize:26,fontWeight:FontWeight.bold)),const SizedBox(height:20),const ListTile(leading:Icon(Icons.cloud_off,color:green),title:Text('Offline rejim'),subtitle:Text('Ma’lumotlar ushbu qurilmada saqlanadi')),ListTile(leading:const Icon(Icons.delete_forever,color:Colors.redAccent),title:const Text('Barcha ma’lumotlarni o‘chirish'),onTap:()async{final ok=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(backgroundColor:panel,title:const Text('Barcha yozuvlar o‘chirilsinmi?'),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Bekor qilish')),TextButton(onPressed:()=>Navigator.pop(c,true),child:const Text('O‘chirish'))]));if(ok==true){setState(()=>entries.clear());await _save();}})]);
  Widget _empty(String s)=>Padding(padding:const EdgeInsets.all(30),child:Center(child:Text(s,style:const TextStyle(color:muted),textAlign:TextAlign.center)));
  IconData _catIcon(String c)=>switch(c){'Oziq-ovqat'=>Icons.restaurant,'Transport'=>Icons.directions_car,'Xarid'=>Icons.shopping_cart,'Uy'=>Icons.home,'Ish haqi'=>Icons.payments, _=>Icons.category};
}

class EntrySheet extends StatefulWidget {const EntrySheet({super.key,required this.isIncome});final bool isIncome;@override State<EntrySheet> createState()=>_EntrySheetState();}
class _EntrySheetState extends State<EntrySheet>{final title=TextEditingController(),amount=TextEditingController(),note=TextEditingController();String category='Oziq-ovqat';DateTime date=DateTime.now();final cats=['Oziq-ovqat','Transport','Xarid','Uy','Ish haqi','Boshqa'];
  @override void dispose(){title.dispose();amount.dispose();note.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Padding(padding:EdgeInsets.fromLTRB(20,20,20,MediaQuery.of(context).viewInsets.bottom+22),child:SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text(widget.isIncome?'Daromad qo‘shish':'Xarajat qo‘shish',style:const TextStyle(fontSize:23,fontWeight:FontWeight.bold)),const SizedBox(height:18),_field(title,'Nomi'),const SizedBox(height:10),_field(amount,'Summa (so‘m)',number:true),const SizedBox(height:10),DropdownButtonFormField<String>(value:category,dropdownColor:panel,decoration:_dec('Kategoriya'),items:cats.map((c)=>DropdownMenuItem(value:c,child:Text(c))).toList(),onChanged:(v)=>setState(()=>category=v!)),const SizedBox(height:10),_field(note,'Izoh (ixtiyoriy)'),const SizedBox(height:18),SizedBox(width:double.infinity,height:52,child:FilledButton(style:FilledButton.styleFrom(backgroundColor:green,foregroundColor:Colors.black),onPressed:_submit,child:const Text('Saqlash',style:TextStyle(fontWeight:FontWeight.bold,fontSize:16))))])));
  InputDecoration _dec(String hint)=>InputDecoration(hintText:hint,filled:true,fillColor:bg,border:OutlineInputBorder(borderRadius:BorderRadius.circular(14),borderSide:BorderSide.none));
  Widget _field(TextEditingController c,String hint,{bool number=false})=>TextField(controller:c,keyboardType:number?TextInputType.number:TextInputType.text,decoration:_dec(hint));
  void _submit(){final n=int.tryParse(amount.text.replaceAll(RegExp(r'[^0-9]'),''));if(title.text.trim().isEmpty||n==null||n<=0){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Nom va to‘g‘ri summa kiriting')));return;}Navigator.pop(context,Entry(id:DateTime.now().microsecondsSinceEpoch.toString(),title:title.text.trim(),amount:n,category:category,date:DateTime.now(),isIncome:widget.isIncome,note:note.text.trim()));}
}
