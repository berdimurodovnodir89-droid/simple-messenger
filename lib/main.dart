// Simple Messenger — Flutter amaliy mashg'ulot
// Muallif: Nodir Berdimurodov (TATU SF, ATS 23-07)

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const MessengerApp());
}

// ===================== RANGLAR =====================
const Color kPrimary = Color(0xFF4F46E5); // indigo
const Color kSecondary = Color(0xFF06B6D4); // cyan
const LinearGradient kGradient = LinearGradient(
  colors: [kPrimary, kSecondary],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

// ===================== ILOVA =====================
class MessengerApp extends StatefulWidget {
  const MessengerApp({super.key});

  @override
  State<MessengerApp> createState() => _MessengerAppState();
}

class _MessengerAppState extends State<MessengerApp> {
  ThemeMode themeMode = ThemeMode.light;

  void toggleTheme() {
    setState(() {
      themeMode =
          themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Simple Messenger',
      themeMode: themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimary),
        scaffoldBackgroundColor: const Color(0xFFF4F6FB),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimary,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: const Color(0xFF0F172A),
      ),
      home: SplashPage(onToggleTheme: toggleTheme),
    );
  }
}

// ===================== MODELLAR =====================
class Message {
  Message({
    required this.text,
    required this.isMe,
    required this.time,
    this.isRead = false,
  });

  final String text;
  final bool isMe;
  final DateTime time;
  bool isRead;
}

class Contact {
  Contact({
    required this.name,
    required this.color,
    required this.status,
    required this.messages,
    this.unread = 0,
  });

  final String name;
  final Color color;
  final String status;
  final List<Message> messages;
  int unread;

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return (parts[0].substring(0, 1) + parts[1].substring(0, 1)).toUpperCase();
  }

  Message? get lastMessage => messages.isEmpty ? null : messages.last;
}

const String kMyName = 'Nodir Berdimurodov';
const String kMyUsername = '@nodirdev';

String formatTime(DateTime t) {
  final h = t.hour.toString().padLeft(2, '0');
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

DateTime todayAt(int h, int m) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day, h, m);
}

List<Contact> createContacts() {
  return [
    Contact(
      name: 'Ali Valiyev',
      color: const Color(0xFF4F46E5),
      status: 'Online',
      unread: 1,
      messages: [
        Message(text: 'Assalomu alaykum!', isMe: false, time: todayAt(9, 0)),
        Message(
            text: 'Va alaykum assalom!',
            isMe: true,
            time: todayAt(9, 1),
            isRead: true),
        Message(
            text: 'Flutter bo‘yicha amaliy ish tayyormi?',
            isMe: false,
            time: todayAt(9, 2)),
        Message(
            text: 'Ha, hozir ishlayapman.',
            isMe: true,
            time: todayAt(9, 3),
            isRead: true),
        Message(
            text: 'Zo‘r! Tayyor bo‘lsa menga ham tashlab yubor 🙂',
            isMe: false,
            time: todayAt(9, 5)),
      ],
    ),
    Contact(
      name: 'ATS 23-07 guruhi',
      color: const Color(0xFF0EA5E9),
      status: '28 a’zo',
      unread: 3,
      messages: [
        Message(
            text: 'Ertaga 1-juftlik bo‘lmaydi', isMe: false, time: todayAt(8, 10)),
        Message(
            text: 'Amaliy ishni kim topshirdi?',
            isMe: false,
            time: todayAt(8, 25)),
        Message(
            text: 'Men bugun topshiraman', isMe: false, time: todayAt(8, 40)),
      ],
    ),
    Contact(
      name: 'Sardor Karimov',
      color: const Color(0xFF10B981),
      status: 'yaqinda tarmoqda edi',
      messages: [
        Message(
            text: 'Kechqurun futbolga chiqamizmi?',
            isMe: false,
            time: todayAt(7, 30)),
        Message(
            text: 'Albatta, soat 7 da',
            isMe: true,
            time: todayAt(7, 45),
            isRead: true),
      ],
    ),
    Contact(
      name: 'Madina Yusupova',
      color: const Color(0xFFF43F5E),
      status: 'Online',
      messages: [
        Message(
            text: 'Kutubxonaga kitobni qaytardingmi?',
            isMe: false,
            time: todayAt(6, 50)),
        Message(
            text: 'Ha, kecha qaytardim', isMe: true, time: todayAt(6, 55)),
      ],
    ),
    Contact(
      name: 'Jasur Aliyev',
      color: const Color(0xFFF59E0B),
      status: 'yaqinda tarmoqda edi',
      messages: [],
    ),
  ];
}

const List<String> kAutoReplies = [
  'Tushunarli 👍',
  'Zo‘r, rahmat!',
  'Hozir band edim, keyinroq yozaman',
  'Ha, albatta 🙂',
  'Qiziq ekan!',
  'Kelishdik 🤝',
  'Ajoyib, davom ettiramiz',
  'Ok, ko‘rib chiqaman',
];

// ===================== UMUMIY WIDGETLAR =====================
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.text,
    required this.color,
    this.radius = 26,
    this.online = false,
  });

  final String text;
  final Color color;
  final double radius;
  final bool online;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: radius * 2,
          height: radius * 2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [color, Color.lerp(color, Colors.white, 0.35)!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            text,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: radius * 0.7,
            ),
          ),
        ),
        if (online)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: radius * 0.55,
              height: radius * 0.55,
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ===================== SPLASH =====================
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.onToggleTheme});

  final VoidCallback onToggleTheme;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 500),
          pageBuilder: (_, __, ___) =>
              HomePage(onToggleTheme: widget.onToggleTheme),
          transitionsBuilder: (_, animation, __, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: kGradient),
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.6, end: 1.0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutBack,
            builder: (context, value, child) =>
                Transform.scale(scale: value, child: child),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 24,
                        offset: Offset(0, 10),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.chat_bubble_rounded,
                    size: 58,
                    color: kPrimary,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Simple Messenger',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'by $kMyName',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
                const SizedBox(height: 40),
                const SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ===================== BOSH SAHIFA (CHATLAR RO'YXATI) =====================
class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.onToggleTheme});

  final VoidCallback onToggleTheme;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<Contact> contacts = createContacts();
  final TextEditingController searchController = TextEditingController();
  String query = '';

  List<Contact> get filtered {
    final list = contacts
        .where((c) => c.name.toLowerCase().contains(query.toLowerCase()))
        .toList();
    list.sort((a, b) {
      final at = a.lastMessage?.time ?? DateTime(2000);
      final bt = b.lastMessage?.time ?? DateTime(2000);
      return bt.compareTo(at);
    });
    return list;
  }

  Future<void> openChat(Contact contact) async {
    setState(() => contact.unread = 0);
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatPage(contact: contact)),
    );
    if (mounted) setState(() {});
  }

  void newChatDialog() {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Yangi chat'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Ism va familiya',
            prefixIcon: const Icon(Icons.person_outline),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final colors = [
                const Color(0xFF8B5CF6),
                const Color(0xFFEC4899),
                const Color(0xFF14B8A6),
                const Color(0xFFEF4444),
                const Color(0xFF3B82F6),
              ];
              final contact = Contact(
                name: name,
                color: colors[Random().nextInt(colors.length)],
                status: 'Online',
                messages: [],
              );
              setState(() => contacts.add(contact));
              Navigator.pop(ctx);
              openChat(contact);
            },
            child: const Text('Yaratish'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final list = filtered;

    return Scaffold(
      drawer: buildDrawer(context, isDark),
      body: Column(
        children: [
          // Gradient sarlavha
          Container(
            decoration: const BoxDecoration(
              gradient: kGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 16, 20),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Builder(
                          builder: (ctx) => IconButton(
                            icon: const Icon(Icons.menu, color: Colors.white),
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                        const Expanded(
                          child: Text(
                            'Simple Messenger',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            isDark ? Icons.light_mode : Icons.dark_mode,
                            color: Colors.white,
                          ),
                          onPressed: widget.onToggleTheme,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: TextField(
                        controller: searchController,
                        onChanged: (v) => setState(() => query = v),
                        style: const TextStyle(color: Colors.white),
                        cursorColor: Colors.white,
                        decoration: InputDecoration(
                          hintText: 'Qidirish...',
                          hintStyle: const TextStyle(color: Colors.white70),
                          prefixIcon:
                              const Icon(Icons.search, color: Colors.white70),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.close,
                                      color: Colors.white70),
                                  onPressed: () {
                                    searchController.clear();
                                    setState(() => query = '');
                                  },
                                ),
                          filled: true,
                          fillColor: const Color(0x33FFFFFF),
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 0),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Chatlar ro'yxati
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off,
                            size: 64, color: Colors.grey.shade400),
                        const SizedBox(height: 8),
                        Text('Hech narsa topilmadi',
                            style: TextStyle(color: Colors.grey.shade500)),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final c = list[i];
                      final last = c.lastMessage;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(18),
                          elevation: isDark ? 0 : 1,
                          shadowColor: const Color(0x22000000),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => openChat(c),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Avatar(
                                    text: c.initials,
                                    color: c.color,
                                    online: c.status == 'Online',
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          c.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 16,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          last == null
                                              ? 'Hali xabar yo‘q'
                                              : (last.isMe ? 'Siz: ' : '') +
                                                  last.text,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: Colors.grey.shade500,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        last == null
                                            ? ''
                                            : formatTime(last.time),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: c.unread > 0
                                              ? kPrimary
                                              : Colors.grey.shade500,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      if (c.unread > 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            gradient: kGradient,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            '${c.unread}',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      else if (last != null && last.isMe)
                                        Icon(
                                          last.isRead
                                              ? Icons.done_all
                                              : Icons.done,
                                          size: 16,
                                          color: last.isRead
                                              ? kSecondary
                                              : Colors.grey,
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: kGradient,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
              color: Color(0x554F46E5),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.transparent,
          elevation: 0,
          onPressed: newChatDialog,
          child: const Icon(Icons.edit, color: Colors.white),
        ),
      ),
    );
  }

  Widget buildDrawer(BuildContext context, bool isDark) {
    return Drawer(
      child: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(gradient: kGradient),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Avatar(
                        text: 'NB',
                        color: kPrimary,
                        radius: 34,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      kMyName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      kMyUsername,
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: const Text('Mening profilim'),
            onTap: () {
              Navigator.pop(context);
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.group_add_outlined),
            title: const Text('Yangi chat'),
            onTap: () {
              Navigator.pop(context);
              newChatDialog();
            },
          ),
          ListTile(
            leading: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            title: Text(isDark ? 'Kunduzgi rejim' : 'Tungi rejim'),
            onTap: () {
              Navigator.pop(context);
              widget.onToggleTheme();
            },
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Ilova haqida'),
            onTap: () {
              Navigator.pop(context);
              showAboutDialog(
                context: context,
                applicationName: 'Simple Messenger',
                applicationVersion: '1.0.0',
                applicationIcon: const Icon(
                  Icons.chat_bubble_rounded,
                  color: kPrimary,
                  size: 40,
                ),
                children: const [
                  Text(
                    'Flutter freymworki yordamida yaratilgan oddiy messenjer.\n\n'
                    'Muallif: $kMyName\n'
                    'TATU Samarqand filiali, ATS 23-07',
                  ),
                ],
              );
            },
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Simple Messenger v1.0.0',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== PROFIL =====================
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E293B) : Colors.white;

    Widget infoTile(IconData icon, String title, String value) {
      return ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0x1A4F46E5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: kPrimary),
        ),
        title: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(title),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: kGradient,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Avatar(text: 'NB', color: kPrimary, radius: 48),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    kMyName,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text('Online',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Material(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              child: Column(
                children: [
                  infoTile(Icons.alternate_email, 'Foydalanuvchi nomi',
                      kMyUsername),
                  infoTile(Icons.school_outlined, 'O‘qish joyi',
                      'TATU Samarqand filiali'),
                  infoTile(Icons.groups_outlined, 'Guruh', 'ATS 23-07'),
                  infoTile(Icons.code, 'Yo‘nalish', 'Kompyuter injiniringi'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== CHAT SAHIFASI =====================
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.contact});

  final Contact contact;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();
  final Random random = Random();

  bool isTyping = false;
  bool showEmoji = false;
  bool hasText = false;
  final List<Timer> timers = [];

  static const List<String> emojis = [
    '😀', '😂', '😍', '🥰', '😎', '🤔', '😢', '😡',
    '👍', '👏', '🙏', '💪', '🔥', '❤️', '🎉', '✅',
  ];

  List<Message> get messages => widget.contact.messages;

  @override
  void initState() {
    super.initState();
    controller.addListener(() {
      final v = controller.text.trim().isNotEmpty;
      if (v != hasText) setState(() => hasText = v);
    });
    scrollToBottom(animated: false);
  }

  void scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients) return;
      final pos = scrollController.position.maxScrollExtent;
      if (animated) {
        scrollController.animateTo(
          pos,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      } else {
        scrollController.jumpTo(pos);
      }
    });
  }

  // Xabar yuborish funksiyasi
  void sendMessage() {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    final msg = Message(text: text, isMe: true, time: DateTime.now());
    setState(() => messages.add(msg));
    controller.clear();
    scrollToBottom();

    // Xabar o'qildi (2 ta ko'k belgi)
    timers.add(Timer(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() => msg.isRead = true);
    }));

    // Javob yozilmoqda...
    timers.add(Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => isTyping = true);
      scrollToBottom();
    }));

    // Avtomatik javob
    timers.add(Timer(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      setState(() {
        isTyping = false;
        messages.add(Message(
          text: kAutoReplies[random.nextInt(kAutoReplies.length)],
          isMe: false,
          time: DateTime.now(),
        ));
      });
      scrollToBottom();
    }));
  }

  void showMessageMenu(Message m) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade400,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Nusxa olish'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: m.text));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Xabar nusxalandi'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text(
                'O‘chirish',
                style: TextStyle(color: Colors.red),
              ),
              onTap: () {
                setState(() => messages.remove(m));
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  void clearChat() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Chatni tozalash'),
        content: const Text('Barcha xabarlar o‘chirilsinmi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Yo‘q'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() => messages.clear());
              Navigator.pop(ctx);
            },
            child: const Text('Ha, o‘chirish'),
          ),
        ],
      ),
    );
  }

  void comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature — tez orada'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    for (final t in timers) {
      t.cancel();
    }
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  // Xabar oynasini yaratish
  Widget buildMessage(Message m, bool isDark) {
    final isMe = m.isMe;
    return GestureDetector(
      onLongPress: () => showMessageMenu(m),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          decoration: BoxDecoration(
            gradient: isMe ? kGradient : null,
            color: isMe
                ? null
                : (isDark ? const Color(0xFF1E293B) : Colors.white),
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(isMe ? 18 : 4),
              bottomRight: Radius.circular(isMe ? 4 : 18),
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                m.text,
                style: TextStyle(
                  color: isMe
                      ? Colors.white
                      : (isDark ? Colors.white : Colors.black87),
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatTime(m.time),
                    style: TextStyle(
                      color: isMe ? Colors.white70 : Colors.grey,
                      fontSize: 11,
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      m.isRead ? Icons.done_all : Icons.done,
                      size: 15,
                      color: Colors.white70,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildTypingBubble(bool isDark) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const TypingDots(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final c = widget.contact;

    return Scaffold(
      // Yuqori panel
      appBar: AppBar(
        foregroundColor: Colors.white,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: kGradient),
        ),
        titleSpacing: 0,
        title: Row(
          children: [
            Avatar(
              text: c.initials,
              color: c.color,
              radius: 20,
              online: c.status == 'Online',
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      isTyping ? 'yozmoqda...' : c.status,
                      key: ValueKey(isTyping),
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white70,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.videocam_outlined),
            onPressed: () => comingSoon('Video qo‘ng‘iroq'),
          ),
          IconButton(
            icon: const Icon(Icons.call_outlined),
            onPressed: () => comingSoon('Qo‘ng‘iroq'),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (v) {
              if (v == 'clear') clearChat();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_outlined),
                    SizedBox(width: 10),
                    Text('Chatni tozalash'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),

      // Asosiy chat qismi
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                FocusScope.of(context).unfocus();
                if (showEmoji) setState(() => showEmoji = false);
              },
              child: messages.isEmpty && !isTyping
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Avatar(
                              text: c.initials, color: c.color, radius: 40),
                          const SizedBox(height: 14),
                          Text(
                            'Hali xabarlar yo‘q',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${c.name} ga birinchi bo‘lib yozing 👋',
                            style: TextStyle(color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: scrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length + 2,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Center(
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1E293B)
                                    : const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Bugun',
                                style: TextStyle(fontSize: 12),
                              ),
                            ),
                          );
                        }
                        if (index == messages.length + 1) {
                          return isTyping
                              ? buildTypingBubble(isDark)
                              : const SizedBox.shrink();
                        }
                        return buildMessage(messages[index - 1], isDark);
                      },
                    ),
            ),
          ),

          // Emoji paneli
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            child: showEmoji
                ? Container(
                    height: 110,
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    child: GridView.count(
                      crossAxisCount: 8,
                      padding: const EdgeInsets.all(8),
                      children: emojis
                          .map(
                            (e) => InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () {
                                controller.text += e;
                                controller.selection =
                                    TextSelection.fromPosition(
                                  TextPosition(offset: controller.text.length),
                                );
                              },
                              child: Center(
                                child: Text(e,
                                    style: const TextStyle(fontSize: 24)),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Xabar yozish qismi
          Container(
            color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF4F6FB),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color:
                              isDark ? const Color(0xFF1E293B) : Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x14000000),
                              blurRadius: 8,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                showEmoji
                                    ? Icons.keyboard
                                    : Icons.emoji_emotions_outlined,
                                color: Colors.grey,
                              ),
                              onPressed: () {
                                FocusScope.of(context).unfocus();
                                setState(() => showEmoji = !showEmoji);
                              },
                            ),
                            Expanded(
                              child: TextField(
                                controller: controller,
                                minLines: 1,
                                maxLines: 4,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                onTap: () {
                                  if (showEmoji) {
                                    setState(() => showEmoji = false);
                                  }
                                },
                                decoration: const InputDecoration(
                                  hintText: 'Xabar yozing...',
                                  border: InputBorder.none,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 12),
                                ),
                                onSubmitted: (_) => sendMessage(),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.attach_file,
                                  color: Colors.grey),
                              onPressed: () => comingSoon('Fayl yuborish'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: hasText
                          ? sendMessage
                          : () => comingSoon('Ovozli xabar'),
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: const BoxDecoration(
                          gradient: kGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x554F46E5),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          child: Icon(
                            hasText ? Icons.send_rounded : Icons.mic,
                            key: ValueKey(hasText),
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ===================== "YOZMOQDA..." ANIMATSIYASI =====================
class TypingDots extends StatefulWidget {
  const TypingDots({super.key});

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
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
            final t = (anim.value - i * 0.2) % 1.0;
            final double dy = -4.0 * max(0.0, sin(t * pi));
            return Transform.translate(
              offset: Offset(0, dy),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: kPrimary,
                  shape: BoxShape.circle,
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
