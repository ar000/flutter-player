import 'package:flutter/material.dart';
import 'player_logic.dart';

class MusicPlayerWidget extends StatelessWidget {
  const MusicPlayerWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF121212),
        border: Border(top: BorderSide(color: Colors.white10)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          _buildSlider(), // Wywołujemy metodę paska postępu
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                _buildSongInfo(), // Wywołujemy info o utworze
                const Spacer(),
                _buildTimeDisplay(), // Wywołujemy czas (00:00 / 03:00)
                const SizedBox(width: 20),
                _buildPlayerControls(), // Wywołujemy przyciski
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleLocateFile() {
    String songFolder = PlayerLogic().getFolderOfCurrentSong();
    if (songFolder.isNotEmpty) {
      PlayerLogic().requestFolderViewChange.value = songFolder;
    }
  }

  Widget _buildSlider() {
    return ValueListenableBuilder<Duration>(
      valueListenable: PlayerLogic().position,
      builder: (context, pos, _) => ValueListenableBuilder<Duration>(
        valueListenable: PlayerLogic().duration,
        builder: (context, dur, _) {
          double maxValue = dur.inMilliseconds.toDouble();
          double currentValue = pos.inMilliseconds.toDouble();
          return SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2,
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 4,
              ), // Ukrywamy kółko dla elegancji
              overlayShape: SliderComponentShape.noOverlay,
            ),
            child: Slider(
              value: currentValue.clamp(0, maxValue),
              max: maxValue > 0 ? maxValue : 1.0,
              onChanged: (v) =>
                  PlayerLogic().seek(Duration(milliseconds: v.toInt())),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSongInfo() {
    return ValueListenableBuilder(
      valueListenable: PlayerLogic().currentSong,
      builder: (context, tag, _) {
        return Row(
          children: [
            IconButton(
              icon: const Icon(
                Icons.location_searching,
                size: 18,
                color: Colors.cyan,
              ),
              onPressed: () => _handleLocateFile(), // Twoja logika namierzania
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tag?.title ?? "Brak utworu",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  tag?.trackArtist ?? "Nieznany artysta",
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildPlayerControls() {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.skip_previous_rounded),
          onPressed: () => PlayerLogic().playPrevious(),
        ),
        ValueListenableBuilder<bool>(
          valueListenable: PlayerLogic().isBuffering,
          builder: (context, buffering, _) {
            if (buffering) {
              return const Padding(
                padding: EdgeInsets.all(8.0),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: Colors.cyan,
                  ),
                ),
              );
            }

            return ValueListenableBuilder<bool>(
              valueListenable: PlayerLogic().isPlaying,
              builder: (context, playing, _) => IconButton(
                icon: Icon(
                  playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
                  size: 40,
                ),
                color: Colors.cyan,
                onPressed: () => PlayerLogic().togglePlay(),
              ),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.skip_next_rounded),
          onPressed: () => PlayerLogic().playNext(),
        ),
      ],
    );
  }

  Widget _buildTimeDisplay() {
    return Row(
      children: [
        ValueListenableBuilder<Duration>(
          valueListenable: PlayerLogic().position,
          builder: (context, pos, _) => Text(
            PlayerLogic().formatDuration(pos),
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ),
        const Text(
          " / ",
          style: TextStyle(fontSize: 12, color: Colors.white24),
        ),
        ValueListenableBuilder<Duration>(
          valueListenable: PlayerLogic().duration,
          builder: (context, dur, _) => Text(
            PlayerLogic().formatDuration(dur),
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ),
      ],
    );
  }
}
