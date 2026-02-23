import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:audiotags/audiotags.dart';
import 'dart:io';
import 'radio_station.dart';

class PlayerLogic {
  static final PlayerLogic _instance = PlayerLogic._internal();
  factory PlayerLogic() => _instance;
  PlayerLogic._internal() {
    // Automatycznie przejdź do następnego, gdy utwór się skończy
    _audioPlayer.onPlayerComplete.listen((event) => playNext());
    // Słuchamy zmiany czasu trwania (pobierane po załadowaniu pliku)
    _audioPlayer.onDurationChanged.listen((d) {
      duration.value = d;
    });

    // Słuchamy aktualnej pozycji (podczas grania)
    _audioPlayer.onPositionChanged.listen((p) {
      position.value = p;
    });
    // Słuchamy stanu odtwarzacza (niektóre błędy i stany buforowania tam trafiają)
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.playing) {
        isBuffering.value = false;
        errorMessage.value = null;
      }
    });

    // Obsługa błędów strumienia
    _audioPlayer.onLog.listen((log) {
      if (log.contains("error") || log.contains("failed")) {
        errorMessage.value = "Błąd połączenia ze strumieniem";
        isBuffering.value = false;
      }
    });

    _audioPlayer.onPositionChanged.listen((p) {
      if (p > const Duration(seconds: 1) && isBuffering.value) {
        isBuffering.value = false; // Mamy dźwięk, wyłączamy kółko
      }
    });

    // Ustawienie globalnego trybu dla streamingu (jeśli wersja biblioteki pozwala)
    _audioPlayer.setReleaseMode(ReleaseMode.stop);
  }

  final AudioPlayer _audioPlayer = AudioPlayer();
  final ValueNotifier<Tag?> currentSong = ValueNotifier<Tag?>(null);
  final ValueNotifier<String> currentPath = ValueNotifier<String>("");
  final ValueNotifier<String> currentPathToScroll = ValueNotifier<String>("");
  final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);
  final ValueNotifier<String> requestFolderViewChange = ValueNotifier("");
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> duration = ValueNotifier(Duration.zero);
  final ValueNotifier<bool> isBuffering = ValueNotifier<bool>(false);
  final ValueNotifier<String?> errorMessage = ValueNotifier<String?>(null);

  bool _isProcessing = false;

  // Lista ścieżek w aktualnym folderze
  List<String> playlist = [];

  Future<void> playRadio(RadioStation station) async {
    if (_isProcessing) return;
    _isProcessing = true;

    errorMessage.value = null;
    isBuffering.value = true; // Start kręcenia kółkiem

    try {
      currentPath.value = station.url; // URL służy nam jako unikalny klucz

      // Czyścimy poprzednie tagi, bo stream może ich nie mieć
      currentSong.value = Tag(
        title: station.name,
        trackArtist: station.description,
        album: "Radio Live",
        pictures: [], // Jeśli masz puste pole w klasie Tag
      );

      await _audioPlayer.stop();
      await Future.delayed(
        const Duration(milliseconds: 200),
      ); // Mała pauza dla systemu
      await _audioPlayer.release();

      await _audioPlayer.play(UrlSource(station.url));

      isPlaying.value = true;

      // W radiu nie znamy czasu trwania
      duration.value = Duration.zero;
      position.value = Duration.zero;
    } catch (e) {
      print("Błąd radia: $e");
    } finally {
      _isProcessing = false;
    }
  }

  Future<void> loadSong(String path, {List<String>? newPlaylist}) async {
    if (_isProcessing) return; // Ignoruj, jeśli właśnie coś ładujemy
    _isProcessing = true;

    if (newPlaylist != null) playlist = newPlaylist;

    try {
      // 1. Natychmiastowa zmiana wizualna (ścieżka), aby UI zareagował bez opóźnień
      currentPath.value = path;

      // 2. Zatrzymanie obecnego utworu przed załadowaniem nowego
      await _audioPlayer.stop();

      // 3. Start odtwarzania
      await _audioPlayer.play(DeviceFileSource(path));
      isPlaying.value = true;

      // 4. Pobieranie tagów (asynchronicznie, nie blokuje odtwarzania)
      AudioTags.read(path).then((tag) {
        currentSong.value = tag;
      });
    } catch (e) {
      print("Błąd odtwarzania: $e");
    } finally {
      _isProcessing = false; // Odblokuj możliwość zmiany
    }
  }

  // Funkcja do przewijania
  void seek(Duration newPosition) {
    _audioPlayer.seek(newPosition);
  }

  void togglePlay() async {
    if (isPlaying.value) {
      // Jeśli to radio (brak czasu trwania), lepiej zrobić Stop
      if (duration.value == Duration.zero) {
        await _audioPlayer.stop();
      } else {
        await _audioPlayer.pause();
      }
      isPlaying.value = false;
    } else {
      // Wznowienie
      if (currentPath.value.startsWith('http')) {
        // Dla radia odpalamy play ponownie, by pobrać świeży strumień
        await _audioPlayer.play(UrlSource(currentPath.value));
      } else {
        await _audioPlayer.resume();
      }
      isPlaying.value = true;
    }
  }

  void playNext() {
    if (_isProcessing) return;
    int currentIndex = playlist.indexOf(currentPath.value);
    if (currentIndex != -1 && currentIndex < playlist.length - 1) {
      loadSong(playlist[currentIndex + 1]);
      currentPathToScroll.value = currentPath.value;
    }
  }

  void playPrevious() {
    if (_isProcessing) return;
    int currentIndex = playlist.indexOf(currentPath.value);
    if (currentIndex > 0) {
      loadSong(playlist[currentIndex - 1]);
      currentPathToScroll.value = currentPath.value;
    }
  }

  String getFolderOfCurrentSong() {
    if (currentPath.value.isEmpty) return "";
    return File(currentPath.value).parent.path;
  }

  // Pomocnicza funkcja do formatowania czasu (np. 03:45)
  String formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String minutes = twoDigits(d.inMinutes.remainder(60));
    String seconds = twoDigits(d.inSeconds.remainder(60));
    return "$minutes:$seconds";
  }
}
