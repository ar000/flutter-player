import 'package:flutter/material.dart';
import 'dart:io';
import 'folders_logic.dart';
import 'package:path/path.dart' as p;
import 'player_logic.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

enum VisibilityState { visible, clippedTop, clippedBottom, offScreen }

class FoldersView extends StatefulWidget {
  const FoldersView({super.key});

  @override
  State<FoldersView> createState() => _FoldersViewState();
}

class _FoldersViewState extends State<FoldersView>
    with AutomaticKeepAliveClientMixin {
  // 1. To wymusza zachowanie stanu
  @override
  bool get wantKeepAlive => true;

  // Dodajemy kontrolery dla nowej listy
  final ItemScrollController _itemScrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  late FoldersLogic _logic = FoldersLogic();
  late String _currentPath;

  @override
  void initState() {
    super.initState();
    _logic = FoldersLogic();
    _currentPath = _logic.rootPath;
    PlayerLogic().currentPathToScroll.addListener(_scrollToActiveItem);
    PlayerLogic().requestFolderViewChange.addListener(() {
      final newPath = PlayerLogic().requestFolderViewChange.value;
      if (newPath.isNotEmpty) {
        _navigateTo(newPath);
        PlayerLogic().requestFolderViewChange.value = "";
        _scrollToActiveItem();
      }
    });
  }

  @override
  void dispose() {
    // Usuwamy słuchaczy, aby nie zaśmiecać pamięci (Memory Leaks)
    PlayerLogic().currentPathToScroll.removeListener(_scrollToActiveItem);
    // Jeśli zapisałeś listener celownika do zmiennej, też warto go tu usunąć
    super.dispose();
  }

  void _scrollToActiveItem() {
    // Pobieramy aktualną listę plików wyświetlaną w tym folderze
    final items = _logic.getFoldersContent(_currentPath);
    final activePath = PlayerLogic().currentPath.value;

    // Szukamy indeksu aktywnego pliku na obecnej liście
    int index = items.indexWhere((item) => item.path == activePath);

    if (index != -1 && _itemScrollController.isAttached) {
      _itemScrollController.scrollTo(
        index: index,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
        alignment: 0.3, // Ustawia element nieco nad środkiem ekranu
      );
    }
  }

  void _navigateTo(String newPath) {
    setState(() {
      _currentPath = newPath;
    });
  }

  VisibilityState _checkVisibility(int index) {
    final positions = _itemPositionsListener.itemPositions.value;
    final itemPosition = positions.where((p) => p.index == index).toList();

    if (itemPosition.isEmpty) return VisibilityState.offScreen;

    final pos = itemPosition.first;

    // Element wystaje u góry (górna krawędź < 0)
    if (pos.itemLeadingEdge < 0) return VisibilityState.clippedTop;

    // Element wystaje na dole (dolna krawędź > 1)
    if (pos.itemTrailingEdge > 1) return VisibilityState.clippedBottom;

    return VisibilityState.visible;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final List<FileSystemEntity> items = _logic.getFoldersContent(_currentPath);
    final bool canGoUp = !_logic.isRoot(_currentPath);
    return Column(
      children: [
        // Pasek nawigacyjny z przyciskiem "W górę"
        Container(
          padding: const EdgeInsets.all(8.0),
          color: Colors.black26,
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_upward),
                onPressed: canGoUp
                    ? () => _navigateTo(_logic.getParentPath(_currentPath))
                    : null,
                tooltip: canGoUp ? "W górę" : "Folder główny",
              ),
              Expanded(
                child: Text(
                  // canGoUp ? _currentPath : _logic.rootName,
                  _currentPath
                      .substring(_logic.pathStartPos)
                      .replaceAll(Platform.pathSeparator, " > "),
                  style: const TextStyle(
                    fontSize: 14,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Lista plików i folderów
        Expanded(
          child: ScrollablePositionedList.builder(
            itemScrollController: _itemScrollController,
            itemPositionsListener: _itemPositionsListener,
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final bool isDirectory = item is Directory;
              final String fullPath = item.path;
              final String displayName = isDirectory
                  ? p.basename(fullPath)
                  : p.basenameWithoutExtension(fullPath);

              // Używamy ValueListenableBuilder, aby reagować na zmianę wybranego utworu
              return ValueListenableBuilder<String>(
                valueListenable: PlayerLogic().currentPath,
                builder: (context, activePath, child) {
                  // Sprawdzamy, czy ten konkretny element jest tym odtwarzanym
                  final bool isSelected = activePath == fullPath;

                  return ListTile(
                    // Zmieniamy tło dla zaznaczonego elementu
                    selected: isSelected,
                    selectedTileColor: Colors.cyan.withValues(
                      alpha: 0.2,
                    ), // Delikatne podświetlenie tła
                    leading: Icon(
                      isDirectory
                          ? Icons
                                .folder_open_rounded // Zaokrąglona ikona folderu
                          : Icons
                                .music_note_rounded, // Ładna ikona nutki dla MP3
                      color: isDirectory
                          ? Colors.amber.shade300
                          : Colors
                                .cyan
                                .shade400, // Turkusowy/cyjanowy kolor dla muzyki
                      size: 28,
                    ),
                    title: Text(displayName),
                    onTap: () {
                      if (isDirectory) {
                        _navigateTo(item.path);
                      } else {
                        // Tworzymy listę samych ścieżek do plików muzycznych z obecnego widoku
                        List<String> musicFiles = items
                            .where((entity) => entity is File)
                            .map((entity) => entity.path)
                            .toList();

                        PlayerLogic().loadSong(
                          fullPath,
                          newPlaylist: musicFiles,
                        );

                        // Inteligentne dosunięcie:
                        final status = _checkVisibility(index);

                        if (status == VisibilityState.clippedTop) {
                          // Jeśli ucięty na górze -> dosuń go do góry (0.0)
                          _itemScrollController.scrollTo(
                            index: index,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                            alignment: 0.0,
                          );
                        } else if (status == VisibilityState.clippedBottom) {
                          // Jeśli ucięty na dole -> dosuń go do dołu (1.0)
                          // UWAGA: możesz dać np. 0.9, żeby nie dotykał samej krawędzi
                          _itemScrollController.scrollTo(
                            index: index,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                            alignment: 0.9,
                          );
                        }
                      }
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
