import 'dart:io';

class FoldersLogic {
  final String rootPath = "D:\\ar\\Muzyka";
  final supportedExtensions = ['.mp3', '.wav', '.flac'];

  int pathStartPos = 0;

  FoldersLogic() {
    pathStartPos = rootPath.lastIndexOf(Platform.pathSeparator) + 1;
  }

  List<FileSystemEntity> getFoldersContent(String path) {
    try {
      final directory = Directory(path);
      if (directory.existsSync()) {
        final items = directory.listSync();

        // Filtrowanie:
        final visibleItems = items.where((item) {
          final name = item.path
              .split(Platform.pathSeparator)
              .last
              .toLowerCase();
          // Zawsze pokazujemy foldery
          if (item is Directory) {
            // Ale filtrujemy ukryte foldery systemowe
            return !name.startsWith('.');
          }

          // return name.endsWith('.mp3');
          return supportedExtensions.any((ext) => name.endsWith(ext));
        }).toList();

        // Sortowanie przefiltrowanej listy
        visibleItems.sort((a, b) {
          if (a is Directory && b is! Directory) return -1;
          if (a is! Directory && b is Directory) return 1;
          return a.path.toLowerCase().compareTo(b.path.toLowerCase());
        });

        return visibleItems;
      }
    } catch (e) {
      print("Błąd: $e");
    }
    return [];
  }

  // Funkcja pomocnicza do pobierania folderu nadrzędnego
  String getParentPath(String currentPath) {
    File systemFile = File(currentPath);
    return systemFile.parent.path;
  }

  // Sprawdza, czy aktualna ścieżka to nasz Root
  bool isRoot(String currentPath) {
    // Porównujemy ścieżki (usuwamy ewentualne końcowe slashe dla pewności)
    return currentPath.replaceAll(Platform.pathSeparator, '') ==
        rootPath.replaceAll(Platform.pathSeparator, '');
  }
}
