import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Dla wibracji
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Dla kluczy
import 'package:google_generative_ai/google_generative_ai.dart'; // Dla AI
import 'package:google_fonts/google_fonts.dart'; // Dla czcionek
import 'package:animated_text_kit/animated_text_kit.dart'; // Dla animacji tekstu

// --- Uruchomienie aplikacji ---

Future<void> main() async {
  // Upewnij się, że widgety są zainicjowane
  WidgetsFlutterBinding.ensureInitialized();
  // Wczytaj klucz API z pliku key.env
  await dotenv.load(fileName: "key.env");
  runApp(const ChatApp());
}

// --- Główna aplikacja ---

class ChatApp extends StatelessWidget {
  const ChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Definiujemy motyw ciemny
    final darkTheme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.deepPurple,
        brightness: Brightness.dark,
      ),
      // Ustawiamy czcionkę globalnie dla całej aplikacji
      textTheme: GoogleFonts.lexendTextTheme(
        ThemeData(brightness: Brightness.dark).textTheme,
      ),
    );

    return MaterialApp(
      title: 'TAVORAAI',
      debugShowCheckedModeBanner: false,
      theme: darkTheme,
      // Głównym ekranem jest teraz NavigationShell
      home: const NavigationShell(),
    );
  }
}

// --- WIDGET: Powłoka nawigacyjna (Główny ekran) ---
// Zarządza dolnym paskiem i przełączaniem ekranów

class NavigationShell extends StatefulWidget {
  const NavigationShell({super.key});

  @override
  State<NavigationShell> createState() => _NavigationShellState();
}

class _NavigationShellState extends State<NavigationShell> {
  int _selectedIndex = 1; // Domyślnie wybrany czat (środkowy)

  // Klucz do komunikacji z ChatScreen (aby odczytać stan _isLoading)
  static final GlobalKey<_ChatScreenState> _chatKey =
  GlobalKey<_ChatScreenState>();

  // Kontroler tekstu jest teraz tutaj, w głównym widoku
  final TextEditingController _textController = TextEditingController();

  // Tytuły dla AppBar
  static const List<String> _titles = <String>[
    'Moje Konto',
    'TavoraAI',
    'Ustawienia',
  ];

  // Lista ekranów z przekazanym kluczem do ChatScreen
  static final List<Widget> _screens = <Widget>[
    const AccountScreenBody(), // Zakładka "Konto"
    ChatScreen(key: _chatKey), // Zakładka "Czat" (przekazujemy klucz)
    const SettingsScreenBody(), // Zakładka "Ustawienia"
  ];

  // Funkcja zmieniająca zakładkę
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // Funkcja wysyłania wiadomości (wywoływana z pola tekstowego)
  void _handleSend() {
    final text = _textController.text.trim();
    // Odczytujemy stan ładowania z ChatScreen przez klucz
    final isLoading = _chatKey.currentState?._isLoading ?? false;

    if (text.isNotEmpty && !isLoading) {
      // Wywołujemy publiczną metodę w ChatScreen
      _chatKey.currentState?.sendMessage(text);
      _textController.clear();
      FocusScope.of(context).unfocus(); // Chowamy klawiaturę
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_selectedIndex]), // Tytuł zmienia się dynamicznie
        centerTitle: true,
        backgroundColor: theme.colorScheme.surfaceVariant,
      ),

      // --- POPRAWKA UKŁADU (ROZWIĄZANIE PROBLEMU NACHODZENIA) ---
      // 'body' to teraz Column, który trzyma listę I pole tekstowe
      body: Column(
        children: [
          // 1. Rozszerzona lista (lub inny ekran)
          Expanded(
            // IndexedStack zachowuje stan ekranów (wiadomości nie znikają)
            child: IndexedStack(
              index: _selectedIndex,
              children: _screens,
            ),
          ),

          // 2. Wskaźnik ładowania (nad polem tekstowym)
          // Pokazuje się tylko na ekranie czatu i gdy bot myśli
          if (_selectedIndex == 1 && (_chatKey.currentState?._isLoading ?? false))
            LinearProgressIndicator(
              minHeight: 2.0,
              color: theme.colorScheme.primary,
              backgroundColor: theme.colorScheme.surfaceVariant,
            ),

          // 3. Pole tekstowe (na dole body)
          // Pokazuje się tylko na ekranie czatu
          if (_selectedIndex == 1)
            _buildInputArea(),
        ],
      ),
      // --- KONIEC POPRAWKI UKŁADU ---

      // Przycisk "dymku" na środku
      floatingActionButton: FloatingActionButton(
        onPressed: () => _onItemTapped(1), // Zawsze przechodzi do czatu
        backgroundColor: _selectedIndex == 1
            ? theme.colorScheme.primary
            : theme.colorScheme.surfaceVariant,
        child: Icon(
          Icons.chat_rounded,
          color: _selectedIndex == 1
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.onSurfaceVariant,
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // Dolny pasek nawigacyjny (JUŻ TYLKO IKONY)
      bottomNavigationBar: BottomAppBar(
        shape: const CircularNotchedRectangle(), // Wycięcie
        notchMargin: 8.0, // Odstęp od "dymku"
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: <Widget>[
            // Ikona "Konto"
            IconButton(
              icon: Icon(
                _selectedIndex == 0
                    ? Icons.person_rounded
                    : Icons.person_outline_rounded,
              ),
              color: _selectedIndex == 0
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
              onPressed: () => _onItemTapped(0),
            ),

            const SizedBox(width: 48), // Miejsce na "dymek" (FAB)

            // Ikona "Ustawienia"
            IconButton(
              icon: Icon(
                _selectedIndex == 2
                    ? Icons.settings_rounded
                    : Icons.settings_outlined,
              ),
              color: _selectedIndex == 2
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
              onPressed: () => _onItemTapped(2),
            ),
          ],
        ),
      ),
    );
  }

  // Funkcja budująca pole tekstowe
  Widget _buildInputArea() {
    // Odczytujemy stan ładowania, aby włączyć/wyłączyć pole
    final bool isLoading = _chatKey.currentState?._isLoading ?? false;
    final theme = Theme.of(context);

    // SafeArea chroni pole tekstowe przed dolnym paskiem systemowym
    return SafeArea(
      top: false, // Ignorujemy górę
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
        color: theme.colorScheme.surface, // Tło dla pola tekstowego
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textController, // Używamy kontrolera z NavigationShell
                onSubmitted: (value) => _handleSend(),
                decoration: InputDecoration(
                  hintText: isLoading ? 'Poczekaj...' : 'Napisz wiadomość...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30.0),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceVariant,
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                minLines: 1,
                maxLines: 5,
                enabled: !isLoading,
              ),
            ),
            const SizedBox(width: 8.0),
            IconButton(
              icon: const Icon(Icons.send_rounded),
              onPressed: isLoading ? null : _handleSend,
              color: isLoading
                  ? theme.colorScheme.onSurface.withOpacity(0.5)
                  : theme.colorScheme.primary,
              iconSize: 30,
            ),
          ],
        ),
      ),
    );
  }
}

// --- WIDGET: Placeholder dla Ekranu Konta ---
class AccountScreenBody extends StatelessWidget {
  const AccountScreenBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Ekran Konta',
        style: TextStyle(fontSize: 24),
      ),
    );
  }
}

// --- WIDGET: Placeholder dla Ekranu Ustawień ---
class SettingsScreenBody extends StatelessWidget {
  const SettingsScreenBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Ekran Ustawień',
        style: TextStyle(fontSize: 24),
      ),
    );
  }
}

// --- Model wiadomości (bez zmian) ---
class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({required this.text, required this.isUser});
}

// --- WIDGET: Ekran czatu (MOCNO ZMODYFIKOWANY) ---
// Zawiera już tylko logikę czatu i listę wiadomości

class ChatScreen extends StatefulWidget {
  // Przyjmuje klucz od NavigationShell
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();

  GenerativeModel? _model;
  ChatSession? _chatSession;

  // Ten stan jest odczytywany przez NavigationShell (dzięki GlobalKey)
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  // Inicjalizacja AI (bez zmian)
  void _initializeChat() {
    final apiKey = dotenv.env['GEMINI_API_KEY'];

    if (apiKey == null || apiKey.isEmpty) {
      print('BŁĄD: Nie znaleziono klucza GEMINI_API_KEY w pliku key.env');
      setState(() {
        _messages.add(ChatMessage(
          text:
          'Błąd konfiguracji: Nie znaleziono klucza API w pliku key.env.',
          isUser: false,
        ));
      });
      return;
    }

    _model = GenerativeModel(
      model: 'gemini-flash-latest',
      apiKey: apiKey,
    );
    _chatSession = _model!.startChat();
  }

  // Funkcja jest teraz publiczna i przyjmuje tekst z zewnątrz
  void sendMessage(String text) async {
    if (_chatSession == null) {
      _handleError('Model AI nie został zainicjowany. Sprawdź klucz API.');
      return;
    }
    if (text.isEmpty || _isLoading) {
      return;
    }

    // Dodajemy wiadomość użytkownika
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: true));
      _isLoading = true; // Ustawiamy ładowanie
    });
    _scrollToBottom();

    // Logika AI (bez zmian)
    try {
      final response = await _chatSession!.sendMessage(
        Content.text(text),
      );
      final botResponse = response.text;

      if (botResponse == null || botResponse.isEmpty) {
        _handleError('Bot nie udzielił odpowiedzi.');
      } else {
        setState(() {
          _messages.add(ChatMessage(text: botResponse, isUser: false));
          HapticFeedback.lightImpact(); // Wibracja
        });
      }
    } catch (e) {
      print('Błąd podczas wysyłania wiadomości: $e');
      _handleError('Wystąpił błąd. Spróbuj ponownie.');
    } finally {
      setState(() {
        _isLoading = false; // Kończymy ładowanie
      });
      _scrollToBottom();
    }
  }

  // Obsługa błędów (bez zmian)
  void _handleError(String errorMessage) {
    setState(() {
      _messages.add(ChatMessage(text: errorMessage, isUser: false));
      _isLoading = false;
    });
  }

  // Przewijanie (bez zmian)
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // Build zwraca teraz TYLKO listę wiadomości
  @override
  Widget build(BuildContext context) {
    // Nie ma Scaffold, AppBar ani Column. Tylko lista.
    return ListView.builder(
      controller: _scrollController,
      // Usunięto duży padding na dole, lista dochodzi do samego końca
      padding: const EdgeInsets.fromLTRB(8.0, 8.0, 8.0, 8.0),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return _buildMessageBubble(message);
      },
    );
  }

  // Funkcja budująca dymek wiadomości z efektem pisania
  Widget _buildMessageBubble(ChatMessage message) {
    final theme = Theme.of(context);

    Widget textWidget;
    if (message.isUser) {
      // Wiadomość użytkownika (statyczna)
      textWidget = Text(
        message.text,
        style: TextStyle(
          fontSize: 16,
          color: theme.colorScheme.onPrimaryContainer,
        ),
      );
    } else {
      // Wiadomość bota (animowana)
      textWidget = AnimatedTextKit(
        animatedTexts: [
          TyperAnimatedText(
            message.text,
            textStyle: TextStyle(
              fontSize: 16,
              color: theme.colorScheme.onSecondaryContainer,
            ),
            speed: const Duration(milliseconds: 30), // Szybkość pisania
          ),
        ],
        isRepeatingAnimation: false, // Animuj tylko raz
        totalRepeatCount: 1,
        displayFullTextOnTap: true, // Pomiń animację po dotknięciu
        onFinished: () {
          _scrollToBottom(); // Przewiń na dół po zakończeniu pisania
        },
      );
    }

    // Dymek (Container)
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5.0, horizontal: 8.0),
        padding: const EdgeInsets.symmetric(vertical: 10.0, horizontal: 16.0),
        decoration: BoxDecoration(
          color: message.isUser
              ? theme.colorScheme.primaryContainer
              : theme.colorScheme.secondaryContainer,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft:
            message.isUser ? const Radius.circular(16) : Radius.zero,
            bottomRight:
            message.isUser ? Radius.zero : const Radius.circular(16),
          ),
        ),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: textWidget, // Wstawiamy statyczny lub animowany tekst
      ),
    );
  }
}