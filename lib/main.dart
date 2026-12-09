// Simple Messenger — Flutter amaliy mashg'ulot
// Muallif: Nodir Berdimurodov (TATU Samarqand filiali, ATS 23-07)
//
// Imkoniyatlar: Telegram uslubidagi dizayn, kontaktlarni telefon raqami bilan
// saqlash, chat, javob berish (reply), emoji, tungi rejim, ma'lumotlarni
// qurilmada saqlash (shared_preferences).

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.instance.load();
  runApp(const MessengerApp());
}

// =====================================================================
// RANGLAR (Telegram palitrasi)
// =====================================================================
class TgColors {
  static const Color primary = Color(0xFF3390EC);
  static const Color appBarLight = Color(0xFF517DA2);
  static const Color appBarDark = Color(0xFF212D3B);
  static const Color bgDark = Color(0xFF17212B);
  static const Color chatBgDark = Color(0xFF0E1621);
  static const Color outLight = Color(0xFFEFFEDD);
  static const Color outDark = Color(0xFF2B5278);
  static const Color inDark = Color(0xFF182533);
  static const Color green = Color(0xFF4FAE4E);
  static const Color online = Color(0xFF4DCB5B);

  static const List<Color> avatars = [
    Color(0xFFE17076),
    Color(0xFFFAA774),
    Color(0xFFA695E7),
    Color(0xFF7BC862),
    Color(0xFF6EC9CB),
    Color(0xFF65AADD),
    Color(0xFFEE7AAE),
  ];

  static Color appBar(BuildContext context) =>
      isDark(context) ? appBarDark : appBarLight;

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
}

// Profil: --dart-define=PROFILE=islom bilan yig'ilsa Aminjonov Islom
const String kProfile = String.fromEnvironment('PROFILE', defaultValue: 'nodir');
const bool kIslom = kProfile == 'islom';
const String kMyName = kIslom ? 'Aminjonov Islom' : 'Nodir Berdimurodov';
const String kMyUsername = kIslom ? 'ATS 23-07' : '@nodirdev';
const String kMyPhoto = kIslom ? 'assets/islom.jpg' : 'assets/profile.jpg';
const String kMyInitials = kIslom ? 'AI' : 'NB';

// =====================================================================
// YORDAMCHI FUNKSIYALAR
// =====================================================================
String two(int n) => n.toString().padLeft(2, '0');

String hhmm(DateTime t) => '${two(t.hour)}:${two(t.minute)}';

const List<String> kMonths = [
  'yanvar', 'fevral', 'mart', 'aprel', 'may', 'iyun',
  'iyul', 'avgust', 'sentabr', 'oktabr', 'noyabr', 'dekabr',
];

const List<String> kWeekDays = ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'];

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String dayLabel(DateTime d) {
  final now = DateTime.now();
  if (sameDay(d, now)) return 'Bugun';
  if (sameDay(d, now.subtract(const Duration(days: 1)))) return 'Kecha';
  final base = '${d.day}-${kMonths[d.month - 1]}';
  return d.year == now.year ? base : '$base ${d.year}';
}

String listTimeLabel(DateTime d) {
  final now = DateTime.now();
  if (sameDay(d, now)) return hhmm(d);
  if (now.difference(d).inDays < 7) return kWeekDays[d.weekday - 1];
  return '${two(d.day)}.${two(d.month)}.${d.year % 100}';
}

String formatPhone(String p) {
  if (p.length != 9) return '+998 $p';
  return '+998 ${p.substring(0, 2)} ${p.substring(2, 5)} '
      '${p.substring(5, 7)} ${p.substring(7, 9)}';
}

DateTime msgDate(Map<String, dynamic> m) =>
    DateTime.tryParse((m['date'] as String?) ?? '') ?? DateTime.now();

/// Yangi xabar (hujjatdagi kabi Map ko'rinishida: text, isMe, time)
Map<String, dynamic> newMessage(
  String text,
  bool isMe, {
  DateTime? at,
  bool read = false,
  String? reply,
  String? replyName,
}) {
  final t = at ?? DateTime.now();
  return {
    'text': text,
    'isMe': isMe,
    'time': hhmm(t),
    'date': t.toIso8601String(),
    'read': read,
    if (reply != null) 'reply': reply,
    if (replyName != null) 'replyName': replyName,
  };
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
}

// =====================================================================
// MODEL: KONTAKT (chat)
// =====================================================================
class Contact {
  Contact({
    required this.id,
    required this.firstName,
    this.lastName = '',
    required this.phone,
    required this.colorIndex,
    List<Map<String, dynamic>>? messages,
    this.unread = 0,
    this.online = false,
    this.isSelf = false,
  }) : messages = messages ?? [];

  factory Contact.self() => Contact(
        id: 'self',
        firstName: 'Saqlangan xabarlar',
        phone: '',
        colorIndex: 5,
        isSelf: true,
      );

  factory Contact.fromJson(Map<String, dynamic> j) => Contact(
        id: (j['id'] as String?) ?? '${DateTime.now().microsecondsSinceEpoch}',
        firstName: (j['firstName'] as String?) ?? '',
        lastName: (j['lastName'] as String?) ?? '',
        phone: (j['phone'] as String?) ?? '',
        colorIndex: (j['colorIndex'] as num?)?.toInt() ?? 0,
        messages: ((j['messages'] as List<dynamic>?) ?? [])
            .map((m) => Map<String, dynamic>.from(m as Map))
            .toList(),
        unread: (j['unread'] as num?)?.toInt() ?? 0,
        online: (j['online'] as bool?) ?? false,
        isSelf: (j['isSelf'] as bool?) ?? false,
      );

  final String id;
  String firstName;
  String lastName;
  String phone;
  final int colorIndex;
  final List<Map<String, dynamic>> messages;
  int unread;
  bool online;
  final bool isSelf;

  String get name =>
      isSelf ? 'Saqlangan xabarlar' : '$firstName $lastName'.trim();

  String get initials {
    final a = firstName.trim();
    final b = lastName.trim();
    final s = (a.isNotEmpty ? a[0] : '') + (b.isNotEmpty ? b[0] : '');
    return s.isEmpty ? '?' : s.toUpperCase();
  }

  Color get color => TgColors.avatars[colorIndex % TgColors.avatars.length];

  String get status {
    if (isSelf) return '';
    return online ? 'online' : 'yaqinda tarmoqda edi';
  }

  Map<String, dynamic>? get last => messages.isEmpty ? null : messages.last;

  DateTime get lastDate => last == null ? DateTime(2000) : msgDate(last!);

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'phone': phone,
        'colorIndex': colorIndex,
        'messages': messages,
        'unread': unread,
        'online': online,
        'isSelf': isSelf,
      };
}

// =====================================================================
// MA'LUMOTLAR OMBORI (qurilmada saqlanadi)
// =====================================================================
class Store extends ChangeNotifier {
  Store._();
  static final Store instance = Store._();

  static const String _key = 'simple_messenger_data_v2';
  static const String _darkKey = 'simple_messenger_dark';

  final ValueNotifier<bool> dark = ValueNotifier<bool>(false);
  List<Contact> contacts = [];
  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      dark.value = _prefs!.getBool(_darkKey) ?? false;
      final raw = _prefs!.getString(_key);
      if (raw != null) {
        final list = jsonDecode(raw) as List<dynamic>;
        contacts = list
            .map((e) => Contact.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (_) {
      contacts = [];
    }
    if (contacts.isEmpty) contacts = seedContacts();
    if (!contacts.any((c) => c.isSelf)) contacts.insert(0, Contact.self());
  }

  void save() {
    notifyListeners();
    _prefs?.setString(
      _key,
      jsonEncode(contacts.map((c) => c.toJson()).toList()),
    );
  }

  void toggleDark() {
    dark.value = !dark.value;
    _prefs?.setBool(_darkKey, dark.value);
  }

  void addContact(Contact c) {
    contacts.add(c);
    save();
  }

  void removeContact(Contact c) {
    contacts.remove(c);
    save();
  }

  Contact? findByPhone(String phone) {
    for (final c in contacts) {
      if (!c.isSelf && c.phone == phone) return c;
    }
    return null;
  }

  Contact get self => contacts.firstWhere((c) => c.isSelf);

  List<Contact> get sortedChats {
    final list = [...contacts];
    list.sort((a, b) => b.lastDate.compareTo(a.lastDate));
    return list;
  }

  List<Contact> get sortedContacts {
    final list = contacts.where((c) => !c.isSelf).toList();
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }
}

List<Contact> seedContacts() {
  final now = DateTime.now();
  DateTime at(int daysAgo, int h, int m) =>
      DateTime(now.year, now.month, now.day - daysAgo, h, m);

  return [
    Contact.self()
      ..messages.add(newMessage(
        'Bu yerga o‘zingiz uchun eslatmalar yozishingiz mumkin 📌',
        true,
        at: at(1, 20, 15),
        read: true,
      )),
    Contact(
      id: 'c1',
      firstName: 'Ali',
      lastName: 'Valiyev',
      phone: '901234567',
      colorIndex: 5,
      online: true,
      messages: [
        newMessage('Assalomu alaykum!', false, at: at(0, 9, 0)),
        newMessage('Va alaykum assalom!', true, at: at(0, 9, 1), read: true),
        newMessage('Flutter bo‘yicha amaliy ish tayyormi?', false,
            at: at(0, 9, 2)),
        newMessage('Ha, hozir ishlayapman.', true, at: at(0, 9, 3), read: true),
      ],
    ),
    Contact(
      id: 'c2',
      firstName: 'Madina',
      lastName: 'Yusupova',
      phone: '935554433',
      colorIndex: 6,
      online: true,
      unread: 2,
      messages: [
        newMessage('Salom! Ertaga darsga kelasanmi?', false, at: at(0, 8, 40)),
        newMessage('Kutubxonaga kitobni ham olib kel 📚', false,
            at: at(0, 8, 41)),
      ],
    ),
    Contact(
      id: 'c3',
      firstName: 'Sardor',
      lastName: 'Karimov',
      phone: '941112233',
      colorIndex: 3,
      messages: [
        newMessage('Kechqurun futbolga chiqamizmi? ⚽', false,
            at: at(1, 18, 30)),
        newMessage('Albatta, soat 7 da', true, at: at(1, 18, 45), read: true),
      ],
    ),
    Contact(
      id: 'c4',
      firstName: 'Jasur',
      lastName: 'Aliyev',
      phone: '977778899',
      colorIndex: 1,
    ),
  ];
}

// =====================================================================
// ILOVA
// =====================================================================
ThemeData buildTheme(bool dark) {
  final scheme = ColorScheme.fromSeed(
    seedColor: TgColors.primary,
    brightness: dark ? Brightness.dark : Brightness.light,
  ).copyWith(primary: TgColors.primary);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? TgColors.bgDark : Colors.white,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? TgColors.appBarDark : TgColors.appBarLight,
      foregroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: TgColors.primary,
      foregroundColor: Colors.white,
      shape: CircleBorder(),
    ),
    drawerTheme: DrawerThemeData(
      backgroundColor: dark ? TgColors.bgDark : Colors.white,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dark ? TgColors.appBarDark : Colors.white,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? TgColors.appBarDark : Colors.white,
    ),
  );
}

class MessengerApp extends StatelessWidget {
  const MessengerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Store.instance.dark,
      builder: (context, dark, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Simple Messenger',
          theme: buildTheme(false),
          darkTheme: buildTheme(true),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          home: const HomePage(),
        );
      },
    );
  }
}

// =====================================================================
// AVATARLAR
// =====================================================================
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.contact,
    this.radius = 27,
    this.showOnline = true,
  });

  final Contact contact;
  final double radius;
  final bool showOnline;

  @override
  Widget build(BuildContext context) {
    if (contact.isSelf) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: TgColors.primary,
        child: Icon(Icons.bookmark, color: Colors.white, size: radius * 0.95),
      );
    }
    final c = contact.color;
    return SizedBox(
      width: radius * 2,
      height: radius * 2,
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color.lerp(c, Colors.white, 0.25)!, c],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              contact.initials,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: radius * 0.72,
              ),
            ),
          ),
          if (showOnline && contact.online)
            Positioned(
              right: radius * 0.02,
              bottom: radius * 0.02,
              child: Container(
                width: radius * 0.5,
                height: radius * 0.5,
                decoration: BoxDecoration(
                  color: TgColors.online,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 2.5,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class MyAvatar extends StatelessWidget {
  const MyAvatar({super.key, this.radius = 30});

  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: Colors.grey.shade400,
      backgroundImage: const AssetImage(kMyPhoto),
    );
  }
}

// =====================================================================
// NAVIGATSIYA
// =====================================================================
Future<void> openChat(BuildContext context, Contact c,
    {bool replace = false}) async {
  c.unread = 0;
  Store.instance.save();
  final route = MaterialPageRoute<void>(builder: (_) => ChatPage(contact: c));
  if (replace) {
    await Navigator.of(context).pushReplacement(route);
  } else {
    await Navigator.of(context).push(route);
  }
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String text,
  required String ok,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Bekor qilish'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: Text(ok),
        ),
      ],
    ),
  );
  return res ?? false;
}

// =====================================================================
// BOSH SAHIFA — CHATLAR RO'YXATI
// =====================================================================
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool searching = false;
  String query = '';
  final TextEditingController searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void stopSearch() {
    setState(() {
      searching = false;
      query = '';
      searchController.clear();
    });
  }

  void chatMenu(Contact c) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Avatar(contact: c, radius: 20, showOnline: false),
              title: Text(c.name,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: c.isSelf ? null : Text(formatPhone(c.phone)),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.mark_chat_read_outlined),
              title: const Text('O‘qilgan deb belgilash'),
              onTap: () {
                c.unread = 0;
                Store.instance.save();
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cleaning_services_outlined),
              title: const Text('Tarixni tozalash'),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await confirmDialog(
                  context,
                  title: 'Tarixni tozalash',
                  text: '${c.name} bilan barcha xabarlar o‘chirilsinmi?',
                  ok: 'Tozalash',
                );
                if (ok) {
                  c.messages.clear();
                  c.unread = 0;
                  Store.instance.save();
                }
              },
            ),
            if (!c.isSelf)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Kontaktni o‘chirish',
                    style: TextStyle(color: Colors.red)),
                onTap: () async {
                  Navigator.pop(ctx);
                  final ok = await confirmDialog(
                    context,
                    title: 'Kontaktni o‘chirish',
                    text: '${c.name} va u bilan yozishmalar o‘chirilsinmi?',
                    ok: 'O‘chirish',
                  );
                  if (ok) Store.instance.removeContact(c);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = TgColors.isDark(context);

    return PopScope(
      canPop: !searching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && searching) stopSearch();
      },
      child: Scaffold(
        drawer: const MainDrawer(),
        appBar: AppBar(
          leading: searching
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: stopSearch,
                )
              : null,
          title: searching
              ? TextField(
                  controller: searchController,
                  autofocus: true,
                  cursorColor: Colors.white,
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                  decoration: const InputDecoration(
                    hintText: 'Qidirish',
                    hintStyle: TextStyle(color: Colors.white60),
                    border: InputBorder.none,
                  ),
                  onChanged: (v) => setState(() => query = v.trim()),
                )
              : const Text('Simple Messenger'),
          actions: [
            if (!searching)
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => setState(() => searching = true),
              )
            else if (query.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  searchController.clear();
                  setState(() => query = '');
                },
              ),
          ],
        ),
        body: ListenableBuilder(
          listenable: Store.instance,
          builder: (context, _) {
            final q = query.toLowerCase();
            final chats = Store.instance.sortedChats
                .where((c) =>
                    q.isEmpty ||
                    c.name.toLowerCase().contains(q) ||
                    c.phone.contains(q.replaceAll(' ', '')))
                .toList();

            if (chats.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search_off,
                        size: 72, color: Colors.grey.shade400),
                    const SizedBox(height: 8),
                    Text('Hech narsa topilmadi',
                        style: TextStyle(color: Colors.grey.shade500)),
                  ],
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 90),
              itemCount: chats.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                indent: 82,
                color: dark ? Colors.white10 : Colors.black12,
              ),
              itemBuilder: (context, i) => ChatTile(
                contact: chats[i],
                onTap: () => openChat(context, chats[i]),
                onLongPress: () => chatMenu(chats[i]),
              ),
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ContactsPage(pickForChat: true),
            ),
          ),
          child: const Icon(Icons.edit),
        ),
      ),
    );
  }
}

class ChatTile extends StatelessWidget {
  const ChatTile({
    super.key,
    required this.contact,
    required this.onTap,
    required this.onLongPress,
  });

  final Contact contact;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final dark = TgColors.isDark(context);
    final last = contact.last;
    final grey = dark ? const Color(0xFF7F91A4) : const Color(0xFF8D8E90);
    final isMine = last != null && last['isMe'] == true;

    String preview;
    if (last == null) {
      preview = contact.isSelf ? 'Xabar yo‘q' : formatPhone(contact.phone);
    } else {
      preview = last['text'] as String;
    }

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
        child: Row(
          children: [
            Avatar(contact: contact),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          contact.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 16.5,
                          ),
                        ),
                      ),
                      if (isMine && !contact.isSelf) ...[
                        Icon(
                          last?['read'] == true ? Icons.done_all : Icons.done,
                          size: 17,
                          color: TgColors.green,
                        ),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        last == null ? '' : listTimeLabel(msgDate(last)),
                        style: TextStyle(fontSize: 13, color: grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          preview,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 15, color: grey),
                        ),
                      ),
                      if (contact.unread > 0)
                        Container(
                          constraints: const BoxConstraints(minWidth: 22),
                          height: 22,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: dark
                                ? const Color(0xFF4FA3E3)
                                : TgColors.primary,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${contact.unread}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// YON MENYU (Drawer) — Telegram uslubida
// =====================================================================
class MainDrawer extends StatelessWidget {
  const MainDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = TgColors.isDark(context);
    final top = MediaQuery.of(context).padding.top;

    void go(Widget page) {
      Navigator.pop(context);
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
    }

    Widget item(IconData icon, String title, VoidCallback onTap,
        {Widget? trailing}) {
      return ListTile(
        leading: Icon(icon,
            color: dark ? const Color(0xFF8C99A6) : const Color(0xFF707579)),
        title: Text(title, style: const TextStyle(fontSize: 15.5)),
        trailing: trailing,
        onTap: onTap,
      );
    }

    return Drawer(
      shape: const RoundedRectangleBorder(),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Container(
            color: TgColors.appBar(context),
            padding: EdgeInsets.fromLTRB(18, top + 18, 8, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      onTap: () => go(const MyProfilePage()),
                      child: const Hero(
                        tag: 'my-photo',
                        child: MyAvatar(radius: 34),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        dark ? Icons.wb_sunny_outlined : Icons.nightlight_round,
                        color: Colors.white,
                      ),
                      onPressed: Store.instance.toggleDark,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  kMyName,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                const Text(
                  kMyUsername,
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          item(Icons.account_circle_outlined, 'Mening profilim',
              () => go(const MyProfilePage())),
          item(Icons.person_add_alt_1_outlined, 'Yangi kontakt',
              () => go(const AddContactPage())),
          item(Icons.contacts_outlined, 'Kontaktlar',
              () => go(const ContactsPage())),
          item(Icons.bookmark_border, 'Saqlangan xabarlar', () {
            Navigator.pop(context);
            openChat(context, Store.instance.self);
          }),
          item(
            Icons.dark_mode_outlined,
            'Tungi rejim',
            Store.instance.toggleDark,
            trailing: Switch(
              value: dark,
              onChanged: (_) => Store.instance.toggleDark(),
            ),
          ),
          Divider(color: dark ? Colors.white10 : Colors.black12),
          item(Icons.info_outline, 'Ilova haqida', () {
            Navigator.pop(context);
            showAboutDialog(
              context: context,
              applicationName: 'Simple Messenger',
              applicationVersion: '2.0.0',
              applicationIcon: const CircleAvatar(
                backgroundColor: TgColors.primary,
                child: Icon(Icons.send, color: Colors.white),
              ),
              children: const [
                Text(
                  'Flutter freymworki yordamida yaratilgan messenjer.\n\n'
                  'Muallif: $kMyName\n'
                  'TATU Samarqand filiali, ATS 23-07',
                ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

// =====================================================================
// KONTAKTLAR RO'YXATI
// =====================================================================
class ContactsPage extends StatelessWidget {
  const ContactsPage({super.key, this.pickForChat = false});

  /// true — "Yangi xabar" oynasi (kontakt tanlansa chat ochiladi)
  final bool pickForChat;

  Future<void> addNew(BuildContext context) async {
    final c = await Navigator.of(context).push<Contact>(
      MaterialPageRoute(builder: (_) => const AddContactPage()),
    );
    if (c != null && context.mounted) {
      await openChat(context, c, replace: pickForChat);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = TgColors.isDark(context);
    final grey = dark ? const Color(0xFF7F91A4) : const Color(0xFF8D8E90);

    return Scaffold(
      appBar: AppBar(
        title: Text(pickForChat ? 'Yangi xabar' : 'Kontaktlar'),
      ),
      body: ListenableBuilder(
        listenable: Store.instance,
        builder: (context, _) {
          final list = Store.instance.sortedContacts;
          return ListView(
            padding: const EdgeInsets.only(bottom: 90),
            children: [
              ListTile(
                leading: const CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0x1A3390EC),
                  child: Icon(Icons.person_add_alt_1, color: TgColors.primary),
                ),
                title: const Text(
                  'Yangi kontakt',
                  style: TextStyle(
                    color: TgColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () => addNew(context),
              ),
              Container(
                width: double.infinity,
                color: dark ? const Color(0xFF232E3C) : const Color(0xFFF1F2F6),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  'Kontaktlar (${list.length})',
                  style: TextStyle(
                    color: grey,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                ),
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Text('Kontaktlar yo‘q',
                        style: TextStyle(color: grey)),
                  ),
                ),
              for (final c in list)
                ListTile(
                  leading: Avatar(contact: c, radius: 22),
                  title: Text(c.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                    c.online
                        ? 'online'
                        : '${formatPhone(c.phone)} · yaqinda tarmoqda edi',
                    style: TextStyle(
                      color: c.online ? TgColors.primary : grey,
                    ),
                  ),
                  onTap: () {
                    if (pickForChat) {
                      openChat(context, c, replace: true);
                    } else {
                      Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => ContactProfilePage(contact: c),
                      ));
                    }
                  },
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => addNew(context),
        child: const Icon(Icons.person_add_alt_1),
      ),
    );
  }
}

// =====================================================================
// YANGI KONTAKT / TAHRIRLASH (telefon raqam bilan saqlash)
// =====================================================================
class AddContactPage extends StatefulWidget {
  const AddContactPage({super.key, this.edit});

  final Contact? edit;

  @override
  State<AddContactPage> createState() => _AddContactPageState();
}

class _AddContactPageState extends State<AddContactPage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController firstController =
      TextEditingController(text: widget.edit?.firstName ?? '');
  late final TextEditingController lastController =
      TextEditingController(text: widget.edit?.lastName ?? '');
  late final TextEditingController phoneController =
      TextEditingController(text: widget.edit?.phone ?? '');
  late final int colorIndex =
      widget.edit?.colorIndex ?? Random().nextInt(TgColors.avatars.length);

  @override
  void dispose() {
    firstController.dispose();
    lastController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  void saveContact() {
    if (!(formKey.currentState?.validate() ?? false)) return;
    final first = firstController.text.trim();
    final last = lastController.text.trim();
    final phone = phoneController.text.trim();

    final edit = widget.edit;
    if (edit != null) {
      edit.firstName = first;
      edit.lastName = last;
      edit.phone = phone;
      Store.instance.save();
      toast(context, 'Kontakt yangilandi');
      Navigator.pop(context, edit);
      return;
    }

    final c = Contact(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      firstName: first,
      lastName: last,
      phone: phone,
      colorIndex: colorIndex,
      online: Random().nextBool(),
    );
    Store.instance.addContact(c);
    toast(context, 'Kontakt saqlandi: ${c.name}');
    Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    final preview = Contact(
      id: 'preview',
      firstName: firstController.text,
      lastName: lastController.text,
      phone: phoneController.text,
      colorIndex: colorIndex,
    );

    InputDecoration deco(String label, IconData icon, {String? prefix}) =>
        InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          prefixText: prefix,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.edit == null ? 'Yangi kontakt' : 'Tahrirlash'),
        actions: [
          IconButton(icon: const Icon(Icons.check), onPressed: saveContact),
        ],
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(child: Avatar(contact: preview, radius: 46)),
            const SizedBox(height: 28),
            TextFormField(
              controller: firstController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: deco('Ism *', Icons.person_outline),
              onChanged: (_) => setState(() {}),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Ismni kiriting' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: lastController,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: deco('Familiya', Icons.badge_outlined),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(9),
              ],
              decoration: deco('Telefon raqam *', Icons.phone_outlined,
                      prefix: '+998 ')
                  .copyWith(hintText: '90 123 45 67'),
              onFieldSubmitted: (_) => saveContact(),
              validator: (v) {
                final p = (v ?? '').trim();
                if (p.length != 9) return 'Raqam 9 ta raqamdan iborat bo‘lsin';
                final other = Store.instance.findByPhone(p);
                if (other != null && other != widget.edit) {
                  return 'Bu raqam allaqachon saqlangan: ${other.name}';
                }
                return null;
              },
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: TgColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: saveContact,
                icon: const Icon(Icons.save_outlined),
                label: Text(
                  widget.edit == null ? 'Saqlash va yozish' : 'Saqlash',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// KONTAKT PROFILI
// =====================================================================
class ContactProfilePage extends StatefulWidget {
  const ContactProfilePage(
      {super.key, required this.contact, this.fromChat = false});

  final Contact contact;
  final bool fromChat;

  @override
  State<ContactProfilePage> createState() => _ContactProfilePageState();
}

class _ContactProfilePageState extends State<ContactProfilePage> {
  @override
  Widget build(BuildContext context) {
    final c = widget.contact;
    final dark = TgColors.isDark(context);
    final grey = dark ? const Color(0xFF7F91A4) : const Color(0xFF8D8E90);

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0E1621) : const Color(0xFFF1F2F6),
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute<Contact>(
                builder: (_) => AddContactPage(edit: c),
              ));
              if (mounted) setState(() {});
            },
          ),
        ],
      ),
      body: ListView(
        children: [
          Container(
            color: TgColors.appBar(context),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
            child: Row(
              children: [
                Avatar(contact: c, radius: 36),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(c.status,
                          style: const TextStyle(color: Colors.white70)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: dark ? TgColors.bgDark : Colors.white,
            child: Column(
              children: [
                ListTile(
                  title: Text(formatPhone(c.phone),
                      style: const TextStyle(fontSize: 16)),
                  subtitle: Text('Mobil', style: TextStyle(color: grey)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chat_bubble_outline,
                            color: TgColors.primary),
                        onPressed: () {
                          if (widget.fromChat) {
                            Navigator.pop(context);
                          } else {
                            openChat(context, c, replace: true);
                          }
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.call_outlined,
                            color: TgColors.primary),
                        onPressed: () => toast(context,
                            'Qo‘ng‘iroq: ${formatPhone(c.phone)} — tez orada'),
                      ),
                    ],
                  ),
                  onLongPress: () {
                    Clipboard.setData(
                        ClipboardData(text: formatPhone(c.phone)));
                    toast(context, 'Raqam nusxalandi');
                  },
                ),
                Divider(
                    height: 1,
                    indent: 16,
                    color: dark ? Colors.white10 : Colors.black12),
                ListTile(
                  title: Text('${c.messages.length} ta xabar'),
                  subtitle: Text('Yozishmalar', style: TextStyle(color: grey)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            color: dark ? TgColors.bgDark : Colors.white,
            child: ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Kontaktni o‘chirish',
                  style: TextStyle(color: Colors.red)),
              onTap: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Kontaktni o‘chirish',
                  text: '${c.name} va u bilan yozishmalar o‘chirilsinmi?',
                  ok: 'O‘chirish',
                );
                if (!ok || !context.mounted) return;
                Store.instance.removeContact(c);
                Navigator.of(context).popUntil((r) => r.isFirst);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// MENING PROFILIM (rasm bilan)
// =====================================================================
class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = TgColors.isDark(context);
    final grey = dark ? const Color(0xFF7F91A4) : const Color(0xFF8D8E90);

    Widget info(String value, String label, {VoidCallback? onTap}) {
      return ListTile(
        title: Text(value, style: const TextStyle(fontSize: 16)),
        subtitle: Text(label, style: TextStyle(color: grey)),
        onTap: onTap,
      );
    }

    return Scaffold(
      backgroundColor: dark ? const Color(0xFF0E1621) : const Color(0xFFF1F2F6),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 360,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsetsDirectional.only(
                  start: 56, bottom: 14, end: 16),
              title: const Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kMyName,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'online',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
              background: GestureDetector(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const PhotoPage()),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const Hero(
                      tag: 'my-photo',
                      child: Image(
                        image: AssetImage(kMyPhoto),
                        fit: BoxFit.cover,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.25),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.55),
                          ],
                          stops: const [0, 0.45, 1],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              color: dark ? TgColors.bgDark : Colors.white,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text(
                      'Ma’lumot',
                      style: TextStyle(
                        color: TgColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!kIslom)
                    info(kMyUsername, 'Foydalanuvchi nomi', onTap: () {
                      Clipboard.setData(const ClipboardData(text: kMyUsername));
                      toast(context, 'Foydalanuvchi nomi nusxalandi');
                    }),
                  info('Kompyuter injiniringi talabasi 👨‍💻', 'Bio'),
                  info('TATU Samarqand filiali', 'O‘qish joyi'),
                  info('ATS 23-07', 'Guruh'),
                  if (!kIslom)
                    info('Python · Django · FastAPI · Flutter', 'Ko‘nikmalar'),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              color: dark ? TgColors.bgDark : Colors.white,
              child: ListTile(
                leading: const Icon(Icons.bookmark_border,
                    color: TgColors.primary),
                title: const Text('Saqlangan xabarlar'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openChat(context, Store.instance.self),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

class PhotoPage extends StatelessWidget {
  const PhotoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text(kMyName, style: TextStyle(fontSize: 17)),
      ),
      body: Center(
        child: InteractiveViewer(
          maxScale: 4,
          child: const Hero(
            tag: 'my-photo',
            child: Image(image: AssetImage(kMyPhoto), fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// CHAT FONI (Telegram uslubidagi naqsh)
// =====================================================================
class ChatBackground extends StatelessWidget {
  const ChatBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = TgColors.isDark(context);
    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          gradient: dark
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFD5E3BD),
                    Color(0xFFB4CE96),
                    Color(0xFF8FB98C),
                  ],
                ),
          color: dark ? TgColors.chatBgDark : null,
        ),
        child: CustomPaint(
          painter: DoodlePainter(
            color: dark
                ? Colors.white.withValues(alpha: 0.035)
                : Colors.white.withValues(alpha: 0.28),
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class DoodlePainter extends CustomPainter {
  DoodlePainter({required this.color});

  final Color color;

  static const List<IconData> icons = [
    Icons.chat_bubble_outline,
    Icons.favorite_border,
    Icons.star_border,
    Icons.music_note,
    Icons.cake_outlined,
    Icons.pets,
    Icons.sports_soccer,
    Icons.local_cafe_outlined,
    Icons.camera_alt_outlined,
    Icons.emoji_emotions_outlined,
    Icons.flight_outlined,
    Icons.lightbulb_outline,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const step = 64.0;
    var i = 0;
    for (double y = 10; y < size.height + step; y += step) {
      final row = (y / step).floor();
      for (double x = (row.isEven ? 8.0 : 40.0); x < size.width + step; x += step) {
        final icon = icons[i % icons.length];
        i += 7;
        final tp = TextPainter(
          text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
              fontFamily: icon.fontFamily,
              package: icon.fontPackage,
              fontSize: 24,
              color: color,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(((i % 5) - 2) * 0.18);
        tp.paint(canvas, Offset.zero);
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant DoodlePainter oldDelegate) =>
      oldDelegate.color != color;
}

// =====================================================================
// XABAR PUFAKCHASI (dumli)
// =====================================================================
class BubblePainter extends CustomPainter {
  BubblePainter({
    required this.color,
    required this.isMe,
    required this.shadow,
  });

  final Color color;
  final bool isMe;
  final bool shadow;

  static const double tail = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const r = Radius.circular(16);
    const s = Radius.circular(5);
    final paint = Paint()..color = color;

    final body = isMe
        ? RRect.fromRectAndCorners(
            Rect.fromLTWH(0, 0, w - tail, h),
            topLeft: r,
            topRight: r,
            bottomLeft: r,
            bottomRight: s,
          )
        : RRect.fromRectAndCorners(
            Rect.fromLTWH(tail, 0, w - tail, h),
            topLeft: r,
            topRight: r,
            bottomLeft: s,
            bottomRight: r,
          );

    final tailPath = Path();
    if (isMe) {
      tailPath
        ..moveTo(w - tail - 2, h - 14)
        ..quadraticBezierTo(w - tail, h - 3, w, h)
        ..lineTo(w - tail - 10, h)
        ..close();
    } else {
      tailPath
        ..moveTo(tail + 2, h - 14)
        ..quadraticBezierTo(tail, h - 3, 0, h)
        ..lineTo(tail + 10, h)
        ..close();
    }

    if (shadow) {
      canvas.drawShadow(Path()..addRRect(body), Colors.black, 0.8, false);
    }
    canvas.drawRRect(body, paint);
    canvas.drawPath(tailPath, paint);
  }

  @override
  bool shouldRepaint(covariant BubblePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.isMe != isMe;
}

// =====================================================================
// CHAT SAHIFASI
// =====================================================================
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.contact});

  final Contact contact;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final FocusNode focusNode = FocusNode();
  final Random random = Random();
  final List<Timer> timers = [];

  bool isTyping = false;
  bool showEmoji = false;
  bool hasText = false;
  bool showScrollDown = false;
  Map<String, dynamic>? replyTo;

  static const List<String> emojis = [
    '😀', '😂', '🤣', '😊', '😍', '🥰', '😘', '😎',
    '🤔', '😴', '😢', '😭', '😡', '🤯', '🥳', '😇',
    '👍', '👎', '👏', '🙏', '💪', '🤝', '👋', '✌️',
    '❤️', '🔥', '⭐', '🎉', '✅', '❌', '💯', '📌',
    '📚', '💻', '📱', '⚽', '☕', '🍕', '🌙', '☀️',
  ];

  static const List<String> autoReplies = [
    'Tushunarli 👍',
    'Zo‘r, rahmat!',
    'Hozir band edim, keyinroq yozaman',
    'Ha, albatta 🙂',
    'Qiziq ekan!',
    'Kelishdik 🤝',
    'Ok, ko‘rib chiqaman',
    'To‘g‘ri aytasan',
  ];

  Contact get c => widget.contact;

  // Chat xabarlari (hujjatdagi kabi List<Map<String, dynamic>>)
  List<Map<String, dynamic>> get messages => c.messages;

  @override
  void initState() {
    super.initState();
    controller.addListener(() {
      final v = controller.text.trim().isNotEmpty;
      if (v != hasText) setState(() => hasText = v);
    });
    scrollController.addListener(() {
      if (!scrollController.hasClients) return;
      final pos = scrollController.position;
      final show = pos.maxScrollExtent - pos.pixels > 300;
      if (show != showScrollDown) setState(() => showScrollDown = show);
    });
    focusNode.addListener(() {
      if (focusNode.hasFocus && showEmoji) setState(() => showEmoji = false);
    });
    scrollToBottom(animated: false);
  }

  @override
  void dispose() {
    for (final t in timers) {
      t.cancel();
    }
    controller.dispose();
    scrollController.dispose();
    focusNode.dispose();
    super.dispose();
  }

  // Chat ro'yxatini oxiriga siljitish
  void scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      final max = scrollController.position.maxScrollExtent;
      if (animated) {
        scrollController.animateTo(
          max,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        scrollController.jumpTo(max);
      }
    });
  }

  // Xabar yuborish funksiyasi
  void sendMessage() {
    String text = controller.text.trim();
    if (text.isEmpty) return; // bo'sh xabar yuborilmaydi

    final reply = replyTo;
    setState(() {
      messages.add(newMessage(
        text,
        true,
        read: c.isSelf,
        reply: reply?['text'] as String?,
        replyName: reply == null
            ? null
            : (reply['isMe'] == true ? 'Siz' : c.name),
      ));
      replyTo = null;
    });

    controller.clear();
    Store.instance.save();
    scrollToBottom();

    if (!c.isSelf) simulateReply(text);
  }

  String makeReply(String text) {
    final t = text.toLowerCase();
    if (t.contains('salom') || t.contains('assalom')) {
      return 'Va alaykum assalom! 😊';
    }
    if (t.contains('qalay') ||
        t.contains('yaxshimi') ||
        t.contains('qandaysan')) {
      return 'Yaxshi, rahmat! O‘zing qalaysan?';
    }
    if (t.contains('rahmat')) return 'Arzimaydi 🙂';
    if (t.contains('flutter') || t.contains('amaliy')) {
      return 'Flutter zo‘r narsa ekan, men ham o‘rganyapman 💪';
    }
    if (t.contains('xayr')) return 'Xayr, ko‘rishguncha! 👋';
    if (t.endsWith('?')) {
      const answers = [
        'Ha, albatta 👍',
        'Hozircha bilmayman 🤔',
        'Keyinroq aytaman',
        'Menimcha, ha',
      ];
      return answers[random.nextInt(answers.length)];
    }
    return autoReplies[random.nextInt(autoReplies.length)];
  }

  // Suhbatdosh javobini simulyatsiya qilish
  void simulateReply(String text) {
    timers.add(Timer(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() {
        for (final m in messages) {
          if (m['isMe'] == true) m['read'] = true;
        }
        c.online = true;
      });
      Store.instance.save();
    }));

    timers.add(Timer(const Duration(milliseconds: 1300), () {
      if (!mounted) return;
      setState(() => isTyping = true);
      scrollToBottom();
    }));

    final int delay = 2600 + min<int>(text.length * 30, 1500);
    timers.add(Timer(Duration(milliseconds: delay), () {
      if (!mounted) return;
      setState(() {
        isTyping = false;
        messages.add(newMessage(makeReply(text), false));
      });
      Store.instance.save();
      scrollToBottom();
    }));
  }

  void messageMenu(Map<String, dynamic> m) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Javob berish'),
              onTap: () {
                Navigator.pop(ctx);
                setState(() => replyTo = m);
                focusNode.requestFocus();
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Nusxa olish'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: m['text'] as String));
                Navigator.pop(ctx);
                toast(context, 'Xabar nusxalandi');
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('O‘chirish',
                  style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  messages.remove(m);
                  if (identical(replyTo, m)) replyTo = null;
                });
                Store.instance.save();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> clearHistory() async {
    final ok = await confirmDialog(
      context,
      title: 'Tarixni tozalash',
      text: 'Barcha xabarlar o‘chirilsinmi?',
      ok: 'Tozalash',
    );
    if (!ok) return;
    setState(() => messages.clear());
    Store.instance.save();
  }

  Future<void> deleteContact() async {
    final ok = await confirmDialog(
      context,
      title: 'Kontaktni o‘chirish',
      text: '${c.name} va u bilan yozishmalar o‘chirilsinmi?',
      ok: 'O‘chirish',
    );
    if (!ok || !mounted) return;
    Store.instance.removeContact(c);
    Navigator.of(context).pop();
  }

  void openProfile() {
    if (c.isSelf) return;
    Navigator.of(context)
        .push(MaterialPageRoute<void>(
          builder: (_) => ContactProfilePage(contact: c, fromChat: true),
        ))
        .then((_) {
      if (mounted) setState(() {});
    });
  }

  // Xabar oynasini yaratish
  Widget buildMessage(Map<String, dynamic> message) {
    final dark = TgColors.isDark(context);
    bool isMe = message['isMe'] == true;
    final read = message['read'] == true;
    final reply = message['reply'] as String?;

    final bubbleColor = isMe
        ? (dark ? TgColors.outDark : TgColors.outLight)
        : (dark ? TgColors.inDark : Colors.white);
    final textColor = dark ? Colors.white : Colors.black87;
    final timeColor = isMe
        ? (dark ? const Color(0xFF7DA8D3) : const Color(0xFF5DAA5C))
        : (dark ? const Color(0xFF6D7F8F) : const Color(0xFFA0ACB6));
    final replyColor = isMe
        ? (dark ? Colors.white : TgColors.green)
        : TgColors.primary;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: GestureDetector(
          onLongPress: () => messageMenu(message),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: CustomPaint(
              painter: BubblePainter(
                color: bubbleColor,
                isMe: isMe,
                shadow: !dark,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isMe ? 10 : 10 + BubblePainter.tail,
                  6,
                  isMe ? 10 + BubblePainter.tail : 10,
                  6,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (reply != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
                        decoration: BoxDecoration(
                          color: replyColor.withValues(alpha: 0.12),
                          border: Border(
                            left: BorderSide(color: replyColor, width: 3),
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              (message['replyName'] as String?) ?? '',
                              style: TextStyle(
                                color: replyColor,
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                            Text(
                              reply,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: textColor.withValues(alpha: 0.8),
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Stack(
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: message['text'] as String,
                                style: TextStyle(
                                  color: textColor,
                                  fontSize: 16,
                                  height: 1.3,
                                ),
                              ),
                              WidgetSpan(
                                child: SizedBox(
                                  width: isMe ? 64 : 42,
                                  height: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                message['time'] as String,
                                style: TextStyle(
                                  color: timeColor,
                                  fontSize: 12,
                                ),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 3),
                                Icon(
                                  read ? Icons.done_all : Icons.done,
                                  size: 16,
                                  color: timeColor,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildDateChip(String text) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: TgColors.isDark(context)
              ? const Color(0x991E2C3A)
              : Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget buildTypingBubble() {
    final dark = TgColors.isDark(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: CustomPaint(
          painter: BubblePainter(
            color: dark ? TgColors.inDark : Colors.white,
            isMe: false,
            shadow: !dark,
          ),
          child: const Padding(
            padding: EdgeInsets.fromLTRB(20, 13, 14, 13),
            child: TypingDots(),
          ),
        ),
      ),
    );
  }

  Widget buildEmptyState() {
    return Center(
      child: Container(
        margin: const EdgeInsets.all(32),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              c.isSelf ? '📌' : '👋',
              style: const TextStyle(fontSize: 48),
            ),
            const SizedBox(height: 10),
            Text(
              c.isSelf ? 'Saqlangan xabarlar' : 'Hali xabarlar yo‘q',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              c.isSelf
                  ? 'Eslatma va fikrlaringizni shu yerda saqlang'
                  : '${c.name}ga birinchi bo‘lib yozing',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = TgColors.isDark(context);
    final barColor = dark ? TgColors.appBarDark : Colors.white;
    final iconGrey = dark ? const Color(0xFF8C99A6) : const Color(0xFF858E99);

    // Sanalar bo'yicha guruhlash
    final items = <Object>[];
    String? lastDay;
    for (var i = 0; i < messages.length; i++) {
      final d = msgDate(messages[i]);
      final key = '${d.year}-${d.month}-${d.day}';
      if (key != lastDay) {
        items.add(dayLabel(d));
        lastDay = key;
      }
      items.add(messages[i]);
    }

    final subtitle = isTyping ? 'yozmoqda...' : c.status;

    return Scaffold(
      // Yuqori panel
      appBar: AppBar(
        titleSpacing: 0,
        title: InkWell(
          onTap: openProfile,
          child: Row(
            children: [
              Avatar(contact: c, radius: 20, showOnline: false),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: (isTyping || c.online)
                              ? const Color(0xFFB8DCFF)
                              : Colors.white70,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (!c.isSelf)
            IconButton(
              icon: const Icon(Icons.call),
              onPressed: () =>
                  toast(context, 'Qo‘ng‘iroq: ${formatPhone(c.phone)} — tez orada'),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) {
              if (v == 'profile') openProfile();
              if (v == 'clear') clearHistory();
              if (v == 'delete') deleteContact();
            },
            itemBuilder: (_) => [
              if (!c.isSelf)
                const PopupMenuItem(
                  value: 'profile',
                  child: Text('Kontaktni ko‘rish'),
                ),
              const PopupMenuItem(
                value: 'clear',
                child: Text('Tarixni tozalash'),
              ),
              if (!c.isSelf)
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Kontaktni o‘chirish',
                      style: TextStyle(color: Colors.red)),
                ),
            ],
          ),
        ],
      ),

      // Asosiy chat qismi
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                const Positioned.fill(child: ChatBackground()),
                GestureDetector(
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    if (showEmoji) setState(() => showEmoji = false);
                  },
                  child: (messages.isEmpty && !isTyping)
                      ? buildEmptyState()
                      : ListView.builder(
                          controller: scrollController,
                          padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
                          itemCount: items.length + 1,
                          itemBuilder: (context, index) {
                            if (index == items.length) {
                              return isTyping
                                  ? buildTypingBubble()
                                  : const SizedBox.shrink();
                            }
                            final item = items[index];
                            if (item is String) return buildDateChip(item);
                            return buildMessage(
                                item as Map<String, dynamic>);
                          },
                        ),
                ),
                if (showScrollDown)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: Material(
                      color: barColor,
                      shape: const CircleBorder(),
                      elevation: 3,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => scrollToBottom(),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Icon(Icons.keyboard_arrow_down,
                              color: iconGrey),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Javob berilayotgan xabar paneli
          if (replyTo != null)
            Container(
              color: barColor,
              padding: const EdgeInsets.fromLTRB(12, 6, 4, 0),
              child: Row(
                children: [
                  const Icon(Icons.reply, color: TgColors.primary),
                  const SizedBox(width: 10),
                  Container(width: 2, height: 36, color: TgColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          replyTo!['isMe'] == true ? 'Siz' : c.name,
                          style: const TextStyle(
                            color: TgColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          replyTo!['text'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: iconGrey),
                    onPressed: () => setState(() => replyTo = null),
                  ),
                ],
              ),
            ),

          // Xabar yozish qismi
          Container(
            color: barColor,
            child: SafeArea(
              top: false,
              bottom: !showEmoji,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    icon: Icon(
                      showEmoji
                          ? Icons.keyboard_outlined
                          : Icons.emoji_emotions_outlined,
                      color: iconGrey,
                    ),
                    onPressed: () {
                      if (showEmoji) {
                        setState(() => showEmoji = false);
                        focusNode.requestFocus();
                      } else {
                        FocusScope.of(context).unfocus();
                        setState(() => showEmoji = true);
                      }
                    },
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      focusNode: focusNode,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.text,
                      textInputAction: TextInputAction.send,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Xabar yozing...',
                        hintStyle: TextStyle(color: iconGrey),
                        border: InputBorder.none,
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                      // Enter / "Yuborish" tugmasi xabarni yuboradi
                      onSubmitted: (_) {
                        sendMessage();
                      },
                      onEditingComplete: () {},
                    ),
                  ),
                  if (!hasText)
                    IconButton(
                      icon: Transform.rotate(
                        angle: 0.6,
                        child: Icon(Icons.attach_file, color: iconGrey),
                      ),
                      onPressed: () => toast(context, 'Fayl yuborish — tez orada'),
                    ),
                  // Xabar yuborish tugmasi
                  hasText
                      ? IconButton(
                          onPressed: sendMessage,
                          icon: const Icon(
                            Icons.send,
                            color: TgColors.primary,
                          ),
                        )
                      : IconButton(
                          onPressed: () =>
                              toast(context, 'Ovozli xabar — tez orada'),
                          icon: Icon(Icons.mic_none, color: iconGrey),
                        ),
                ],
              ),
            ),
          ),

          // Emoji paneli
          if (showEmoji)
            Container(
              height: 250,
              color: barColor,
              child: SafeArea(
                top: false,
                child: GridView.count(
                  crossAxisCount: 8,
                  padding: const EdgeInsets.all(6),
                  children: [
                    for (final e in emojis)
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          final sel = controller.selection;
                          final text = controller.text;
                          final start = sel.isValid ? sel.start : text.length;
                          final end = sel.isValid ? sel.end : text.length;
                          final newText = text.replaceRange(start, end, e);
                          controller.value = TextEditingValue(
                            text: newText,
                            selection: TextSelection.collapsed(
                                offset: start + e.length),
                          );
                        },
                        child: Center(
                          child: Text(e, style: const TextStyle(fontSize: 26)),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// =====================================================================
// "YOZMOQDA..." ANIMATSIYASI
// =====================================================================
class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (i) {
            final t = (anim.value - i * 0.18) % 1.0;
            final double k = max(0.0, sin(t * pi));
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 2.5),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: const Color(0xFF8D9BA8)
                    .withValues(alpha: 0.4 + 0.6 * k),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
}
