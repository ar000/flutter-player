import 'package:flutter/material.dart';
import 'player_logic.dart';

class MusicPlayerWidget extends StatelessWidget {
  const MusicPlayerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: PlayerLogic().currentSong,
      builder: (context, tag, child) {
        // Jeśli nie wybrano utworu, wyświetl placeholder
        String title = tag?.title ?? "Nieznany utwór";
        String artist = tag?.trackArtist ?? "Nieznany wykonawca";

        // Jeśli tagów nie ma, spróbujmy wyciągnąć nazwę z samej ścieżki
        if (tag == null && PlayerLogic().currentPath.value.isNotEmpty) {
          title = PlayerLogic().currentPath.value.split('\\').last;
        }

        return Container(
          height: 70,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: const BoxDecoration(
            color: Color(0xFF121212),
            border: Border(top: BorderSide(color: Colors.white10)),
          ),
          child: Row(
            children: [
              // ikona "pokaż folder i plik"
              IconButton(
                icon: const Icon(
                  Icons.location_searching_rounded,
                  size: 20,
                  color: Colors.grey,
                ),
                tooltip: "Pokaż bieżący plik w folderze",
                onPressed: () {
                  String songFolder = PlayerLogic().getFolderOfCurrentSong();
                  if (songFolder.isNotEmpty) {
                    // Wywołujemy nawigację w widoku (musimy to zsynchronizować)
                    // Najprościej będzie użyć powiadomienia, które FoldersView odbierze
                    PlayerLogic().requestFolderViewChange.value = songFolder;
                  }
                },
              ),
              // Miniaturka okładki (jeśli jest w tagach)
              Container(
                width: 50,
                height: 50,
                margin: const EdgeInsets.fromLTRB(0, 0, 12, 0),
                decoration: BoxDecoration(
                  color: Colors.grey.shade900,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: tag?.pictures.isNotEmpty == true
                    ? Image.memory(tag!.pictures.first.bytes, fit: BoxFit.cover)
                    : const Icon(Icons.music_note, color: Colors.white24),
              ),
              // Informacje o utworze
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      artist,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Przycisk Play (tutaj możesz dodać resztę kontrolek)
              Expanded(
                flex: 3,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.skip_previous_rounded),
                      onPressed: () => PlayerLogic().playPrevious(),
                    ),
                    // Przycisk Play/Pause (nasłuchuje stanu isPlaying)
                    ValueListenableBuilder<bool>(
                      valueListenable: PlayerLogic().isPlaying,
                      builder: (context, playing, child) {
                        return IconButton(
                          icon: Icon(
                            playing
                                ? Icons.pause_circle_filled
                                : Icons.play_circle_fill,
                            size: 45,
                          ),
                          color: Colors.cyan,
                          onPressed: () => PlayerLogic().togglePlay(),
                        );
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.skip_next_rounded),
                      onPressed: () => PlayerLogic().playNext(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
