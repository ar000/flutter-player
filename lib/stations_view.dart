import 'dart:io';
import 'package:flutter/material.dart';
import 'package:csv/csv.dart';
import 'package:path/path.dart' as p;
import 'player_logic.dart'; // Import Twojej logiki
import 'radio_station.dart';

class RadioView extends StatefulWidget {
  const RadioView({super.key});

  @override
  State<RadioView> createState() => _RadioViewState();
}

class _RadioViewState extends State<RadioView> {
  List<RadioStation> stations = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStations();
  }

  Future<void> _loadStations() async {
    try {
      // 1. Znajdź ścieżkę (folder główny projektu w debug / folder exe w release)
      String baseDir = Directory.current.path;
      File csvFile = File(p.join(baseDir, 'stations.csv'));

      if (await csvFile.exists()) {
        // 2. Wczytaj surowy tekst z pliku
        final input = await csvFile.readAsString();

        // 3. Konwertuj CSV na listę (używamy przecinka jako separatora)
        List<List<dynamic>> rows = const CsvToListConverter().convert(input);

        // 4. Mapuj wiersze na obiekty RadioStation
        stations = rows.map((row) {
          return RadioStation(
            name: row[0].toString().trim(),
            url: row[1].toString().trim(),
            description: row.length > 2 ? row[2].toString().trim() : "",
          );
        }).toList();
      } else {
        print("Nie znaleziono pliku stations.csv w: ${csvFile.path}");
      }
    } catch (e) {
      print("Błąd wczytywania CSV: $e");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (stations.isEmpty) {
      return const Center(
        child: Text("Brak stacji. Sprawdź plik stations.csv"),
      );
    }

    return ListView.builder(
      itemCount: stations.length,
      itemBuilder: (context, index) {
        final station = stations[index];

        return ValueListenableBuilder<String>(
          valueListenable: PlayerLogic().currentPath,
          builder: (context, currentUrl, _) {
            bool isPlayingThis = currentUrl == station.url;

            return ListTile(
              leading: Icon(
                isPlayingThis ? Icons.radio_button_checked : Icons.radio,
                color: isPlayingThis ? Colors.cyan : Colors.white54,
              ),
              title: Text(
                station.name,
                style: TextStyle(
                  color: isPlayingThis ? Colors.cyan : Colors.white,
                  fontWeight: isPlayingThis
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
              ),
              subtitle: station.description.isNotEmpty
                  ? Text(
                      station.description,
                      style: const TextStyle(fontSize: 11),
                    )
                  : null,
              onTap: () => PlayerLogic().playRadio(station),
            );
          },
        );
      },
    );
  }
}
