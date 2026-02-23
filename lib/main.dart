import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import 'folders_view.dart';
import 'stations_view.dart';
import 'music_player_widget.dart';
import 'settings_view.dart';
import 'player_logic.dart';
import 'package:flutter/services.dart';

void main() async {
  // 1. Wymagane przy asynchronicznym main
  WidgetsFlutterBinding.ensureInitialized();

  // 2. Inicjalizacja managera okna
  await windowManager.ensureInitialized();

  WindowOptions windowOptions = const WindowOptions(
    size: Size(600, 800), // Startowy rozmiar w pikselach
    minimumSize: Size(400, 400), // Minimalny rozmiar (opcjonalnie)
    center: true, // Wyśrodkowanie na ekranie
    backgroundColor: Colors.transparent,
    skipTaskbar: false,
    titleBarStyle: TitleBarStyle.normal, //jeśli hidden to ukrywa ramkę
  );

  // 3. Pokazanie okna po ustawieniu opcji
  windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.show();
    await windowManager.focus();
  });

  runApp(const MyWindowsApp());
}

class MyWindowsApp extends StatelessWidget {
  const MyWindowsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flutter Windows App',
      // Ustawienie ciemnego motywu dla całej aplikacji
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(
          0xFF1E1E1E,
        ), // Ciemne tło w stylu Windows
      ),
      home: const MainNavigationPage(),
    );
  }
}

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  // int _selectedIndex = 0;

  // Lista widoków, które będziemy później przenosić do osobnych plików
  final List<Widget> _pages = [const FoldersView(), RadioView()];

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.space): () {
          PlayerLogic().togglePlay();
        },
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () {
          PlayerLogic().playNext();
        },
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () {
          PlayerLogic().playPrevious();
        },
      },
      child: Focus(
        autofocus: true, // Ważne, aby okno przechwytywało klawisze
        child: DefaultTabController(
          length: 2,
          child: Scaffold(
            // Brak AppBar zgodnie z życzeniem
            body: Column(
              children: [
                // Górny pasek kart (TabBar)
                const TabBar(
                  tabs: [
                    Tab(icon: Icon(Icons.folder), text: 'Foldery'),
                    Tab(icon: Icon(Icons.list), text: 'Lista'),
                  ],
                ),
                // Główna zawartość
                Expanded(child: TabBarView(children: _pages)),
              ],
            ),

            // Dolny pasek nawigacji
            bottomNavigationBar: SizedBox(
              // height: 70,
              child: Stack(
                children: [
                  // Nasz odtwarzacz zajmuje cały dół
                  const MusicPlayerWidget(),

                  // Ikona ustawień w prawym dolnym rogu
                  Positioned(
                    right: 8,
                    bottom: 10,
                    child: IconButton(
                      icon: const Icon(Icons.settings, color: Colors.grey),
                      onPressed: () {
                        // Tutaj logika przejścia do ustawień
                        // (możemy to zrobić np. otwierając okno dialogowe lub zmieniając stronę)
                        print("Otwieram ustawienia");
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
