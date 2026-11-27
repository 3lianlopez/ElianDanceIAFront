import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';

import '../models/video_editor_data.dart';

class AudioAlignmentPicker extends StatefulWidget {
  const AudioAlignmentPicker({
    required this.canAnalyze,
    required this.isBusy,
    required this.localAudioPath,
    required this.candidates,
    required this.selectedCandidate,
    required this.onAnalyze,
    required this.onSelect,
    super.key,
  });

  final bool canAnalyze;
  final bool isBusy;
  final String? localAudioPath;
  final List<AudioAlignmentCandidate> candidates;
  final AudioAlignmentCandidate? selectedCandidate;
  final VoidCallback onAnalyze;
  final ValueChanged<AudioAlignmentCandidate> onSelect;

  @override
  State<AudioAlignmentPicker> createState() => _AudioAlignmentPickerState();
}

class _AudioAlignmentPickerState extends State<AudioAlignmentPicker> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<void>? _completionSubscription;
  Timer? _previewTimer;
  double? _playingOffset;

  @override
  void initState() {
    super.initState();
    _completionSubscription = _player.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _playingOffset = null);
    });
  }

  @override
  void didUpdateWidget(covariant AudioAlignmentPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.localAudioPath != widget.localAudioPath) {
      unawaited(_stopPreview());
    }
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _completionSubscription?.cancel();
    unawaited(_player.dispose());
    super.dispose();
  }

  Future<void> _togglePreview(AudioAlignmentCandidate candidate) async {
    final path = widget.localAudioPath;
    if (path == null) return;
    if (_playingOffset == candidate.videoOffsetSeconds) {
      await _stopPreview();
      return;
    }

    _previewTimer?.cancel();
    try {
      await _player.stop();
      final sourceUri = Uri.tryParse(path);
      final source =
          sourceUri != null &&
              (sourceUri.scheme == 'blob' ||
                  sourceUri.scheme == 'http' ||
                  sourceUri.scheme == 'https')
          ? UrlSource(path)
          : DeviceFileSource(path);
      await _player.play(
        source,
        position: Duration(
          milliseconds: (candidate.videoOffsetSeconds * 1000).round().clamp(
            0,
            0x7fffffff,
          ),
        ),
      );
      if (!mounted) return;
      setState(() => _playingOffset = candidate.videoOffsetSeconds);
      _previewTimer = Timer(
        const Duration(seconds: 12),
        () => unawaited(_stopPreview()),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _playingOffset = null);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text('No se pudo reproducir el fragmento: $error')),
      );
    }
  }

  Future<void> _stopPreview() async {
    _previewTimer?.cancel();
    try {
      await _player.stop();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text('No se pudo detener la reproducción: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _playingOffset = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: widget.isBusy || !widget.canAnalyze
              ? null
              : widget.onAnalyze,
          icon: const Icon(Icons.manage_search),
          label: const Text('Buscar fragmentos coincidentes'),
        ),
        const SizedBox(height: 6),
        const Text(
          'Busca hasta 15 fragmentos y compara picos más cercanos y huella '
          'espectral; no transcribe la letra. Puedes escuchar 12 segundos '
          'y elegir el fragmento.',
          style: TextStyle(color: Color(0xFFB8B8CD)),
        ),
        if (widget.localAudioPath == null && widget.candidates.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Para escuchar, selecciona una canción desde un archivo local.',
              style: TextStyle(color: Color(0xFFFFD18B)),
            ),
          ),
        if (widget.candidates.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final candidate in widget.candidates) _buildCandidate(candidate),
        ],
      ],
    );
  }

  Widget _buildCandidate(AudioAlignmentCandidate candidate) {
    final selected = widget.selectedCandidate == candidate;
    final isPlaying = _playingOffset == candidate.videoOffsetSeconds;
    return Card(
      color: selected ? const Color(0xFF20352F) : const Color(0xFF10131F),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        leading: Icon(
          selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
          color: selected ? const Color(0xFF71E1C5) : Colors.white54,
        ),
        title: Text(
          'Fragmento ${candidate.formattedVideoOffset}'
          '${selected ? ' · seleccionado' : ''}',
          style: const TextStyle(color: Colors.white),
        ),
        subtitle: Text(
          'Picos ${(candidate.peakConfidence * 100).round()}% · '
          'huella espectral ${(candidate.contentSimilarity * 100).round()}% · '
          'índice relativo ${(candidate.confidence * 100).round()}%',
          style: const TextStyle(color: Color(0xFFB8B8CD)),
        ),
        trailing: IconButton(
          tooltip: isPlaying ? 'Detener vista previa' : 'Escuchar 12 segundos',
          onPressed: widget.isBusy || widget.localAudioPath == null
              ? null
              : () => _togglePreview(candidate),
          icon: Icon(
            isPlaying ? Icons.stop_circle_outlined : Icons.play_circle,
          ),
        ),
        onTap: widget.isBusy ? null : () => widget.onSelect(candidate),
      ),
    );
  }
}
