import 'dart:math' as math;
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:provider/provider.dart';
import '../services/audio_player_service.dart';

class AudioPlayerScreen extends StatelessWidget {
  const AudioPlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final player = context.watch<AudioPlayerService>();
    final song = player.currentSong;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Minimize player',
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Now playing'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Play queue',
            icon: const Icon(Icons.queue_music_rounded),
            onPressed: () => _showQueue(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: song == null
          ? const Center(child: Text('Select a song from your library'))
          : SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final artworkSize = math.min(
                    350.0,
                    math.min(
                      constraints.maxWidth - 64,
                      math.max(160.0, constraints.maxHeight * 0.37),
                    ),
                  );
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: artworkSize,
                                height: artworkSize,
                                clipBehavior: Clip.antiAlias,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      theme.colorScheme.primary.withValues(
                                        alpha: 0.3,
                                      ),
                                      theme.colorScheme.secondary.withValues(
                                        alpha: 0.12,
                                      ),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: theme.colorScheme.primary.withValues(
                                      alpha: 0.25,
                                    ),
                                  ),
                                ),
                                child: song.coverUrl != null
                                    ? Image.network(
                                        song.coverUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            _record(theme),
                                      )
                                    : _record(theme),
                              ),
                            ),
                            const SizedBox(height: 26),
                            Text(
                              song.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              song.artist,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 20),
                            _SeekBar(key: ValueKey(song.id), player: player),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _control(
                                  context,
                                  Icons.shuffle_rounded,
                                  player.toggleShuffle,
                                  label: player.isShuffled
                                      ? 'Shuffle on'
                                      : 'Shuffle off',
                                  active: player.isShuffled,
                                ),
                                _control(
                                  context,
                                  Icons.skip_previous_rounded,
                                  player.playPrevious,
                                  label: 'Previous song',
                                  size: 32,
                                ),
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [
                                        theme.colorScheme.primary,
                                        theme.colorScheme.secondary,
                                      ],
                                    ),
                                  ),
                                  child: IconButton(
                                    tooltip: player.isPlaying
                                        ? 'Pause'
                                        : 'Play',
                                    onPressed: player.playPause,
                                    icon: Icon(
                                      player.isPlaying
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 38,
                                    ),
                                  ),
                                ),
                                _control(
                                  context,
                                  Icons.skip_next_rounded,
                                  player.playNext,
                                  label: 'Next song',
                                  size: 32,
                                ),
                                _control(
                                  context,
                                  player.repeatMode == RepeatMode.one
                                      ? Icons.repeat_one_rounded
                                      : Icons.repeat_rounded,
                                  player.toggleRepeatMode,
                                  label: 'Repeat: ${player.repeatMode.name}',
                                  active: player.repeatMode != RepeatMode.off,
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            Container(
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: theme.colorScheme.outlineVariant
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Column(
                                children: [
                                  SwitchListTile.adaptive(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 4,
                                    ),
                                    secondary: Icon(
                                      Icons.playlist_play_rounded,
                                      color: theme.colorScheme.primary,
                                    ),
                                    title: const Text('Autoplay'),
                                    subtitle: const Text(
                                      'Play the next song automatically',
                                    ),
                                    activeTrackColor: theme.colorScheme.primary,
                                    value: player.autoPlayNext,
                                    onChanged: player.setAutoPlayNext,
                                  ),
                                  const Divider(
                                    height: 1,
                                    indent: 16,
                                    endIndent: 16,
                                  ),
                                  ListTile(
                                    leading: Icon(
                                      Icons.queue_music_rounded,
                                      color: theme.colorScheme.primary,
                                    ),
                                    title: const Text('Play queue'),
                                    subtitle: Text(
                                      '${player.currentIndex + 1} of ${player.playlist.length} songs',
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap: () => _showQueue(context),
                                  ),
                                ],
                              ),
                            ),
                            if (player.playbackError != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 16),
                                child: Text(
                                  player.playbackError!,
                                  style: TextStyle(
                                    color: theme.colorScheme.error,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }

  Widget _record(ThemeData theme) => Center(
    child: FractionallySizedBox(
      widthFactor: 0.7,
      heightFactor: 0.7,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: theme.scaffoldBackgroundColor.withValues(alpha: 0.65),
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
            width: 12,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.music_note_rounded,
            size: 64,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    ),
  );

  Widget _control(
    BuildContext context,
    IconData icon,
    VoidCallback onPressed, {
    required String label,
    bool active = false,
    double size = 24,
  }) => IconButton(
    tooltip: label,
    onPressed: onPressed,
    icon: Icon(icon, size: size),
    color: active
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant,
    style: IconButton.styleFrom(
      backgroundColor: active
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
          : null,
    ),
  );

  void _showQueue(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Consumer<AudioPlayerService>(
          builder: (context, player, _) => Column(
            children: [
              ListTile(
                title: Text(
                  'Play queue',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                trailing: IconButton(
                  tooltip: 'Close queue',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: player.playlist.length,
                  itemBuilder: (context, index) {
                    final song = player.playlist[index];
                    return ListTile(
                      selected: index == player.currentIndex,
                      leading: Icon(
                        index == player.currentIndex
                            ? Icons.graphic_eq
                            : Icons.music_note,
                      ),
                      title: Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(song.artist, maxLines: 1),
                      onTap: () => player.playAtIndex(index),
                      trailing: IconButton(
                        tooltip: 'Remove from queue',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => player.removeFromPlaylist(song.id),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeekBar extends StatefulWidget {
  final AudioPlayerService player;
  const _SeekBar({super.key, required this.player});

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _dragPosition;
  bool _seeking = false;

  String _time(Duration value) {
    final seconds = value.inSeconds.clamp(0, 86400000);
    final minutes = (seconds ~/ 60).toString().padLeft(2, '0');
    return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = widget.player.totalDuration.inMilliseconds.toDouble();
    return ValueListenableBuilder<Duration>(
      valueListenable: widget.player.positionNotifier,
      builder: (context, position, _) {
        final value = (_dragPosition ?? position.inMilliseconds.toDouble())
            .clamp(0.0, math.max(duration, 0.0))
            .toDouble();
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                trackShape: const RoundedRectSliderTrackShape(),
                thumbShape: RoundSliderThumbShape(
                  enabledThumbRadius: _dragPosition != null ? 9 : 6,
                ),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
                activeTrackColor: theme.colorScheme.primary,
                thumbColor: theme.colorScheme.primary,
                inactiveTrackColor: theme.colorScheme.primary.withValues(
                  alpha: 0.16,
                ),
              ),
              child: Slider(
                value: value,
                min: 0,
                max: duration > 0 ? duration : 1,
                semanticFormatterCallback: (value) =>
                    _time(Duration(milliseconds: value.round())),
                onChangeStart: duration > 0 && !_seeking
                    ? (value) => setState(() => _dragPosition = value)
                    : null,
                onChanged: duration > 0 && !_seeking
                    ? (value) => setState(() => _dragPosition = value)
                    : null,
                onChangeEnd: duration > 0 && !_seeking
                    ? (value) async {
                        setState(() {
                          _dragPosition = value;
                          _seeking = true;
                        });
                        try {
                          await widget.player.seek(
                            Duration(milliseconds: value.round()),
                          );
                        } finally {
                          if (mounted)
                            setState(() {
                              _dragPosition = null;
                              _seeking = false;
                            });
                        }
                      }
                    : null,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _time(Duration(milliseconds: value.round())),
                  style: theme.textTheme.bodySmall,
                ),
                Text(
                  duration > 0 ? _time(widget.player.totalDuration) : '--:--',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
