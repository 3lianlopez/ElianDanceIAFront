import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../controllers/gameplay_highlights_controller.dart';
import '../core/file_picker_web_options.dart';
import '../models/gameplay_highlight.dart';
import '../models/workflow_selection.dart';
import '../services/google_auth_service.dart';
import '../widgets/audio_alignment_picker.dart';

class ArcRaidersHighlightsScreen extends StatefulWidget {
  const ArcRaidersHighlightsScreen({
    required this.user,
    required this.accessToken,
    required this.platform,
    required this.controller,
    required this.isBusy,
    required this.onSignOut,
    required this.onBack,
    super.key,
  });

  final GoogleUser user;
  final String accessToken;
  final PublishingPlatform platform;
  final GameplayHighlightsController controller;
  final bool isBusy;
  final VoidCallback onSignOut;
  final VoidCallback onBack;

  @override
  State<ArcRaidersHighlightsScreen> createState() =>
      _ArcRaidersHighlightsScreenState();
}

class _ArcRaidersHighlightsScreenState
    extends State<ArcRaidersHighlightsScreen> {
  late final TextEditingController _titleController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.controller.title);
    widget.controller.addListener(_syncTitle);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncTitle);
    _titleController.dispose();
    super.dispose();
  }

  void _syncTitle() {
    final title = widget.controller.title;
    if (_titleController.text == title) return;
    _titleController.value = TextEditingValue(
      text: title,
      selection: TextSelection.collapsed(offset: title.length),
    );
  }

  Future<void> _selectVideos() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.video,
        webOptions: localFilePickerWebOptions,
      );
      if (files.isEmpty) return;
      final clips = <GameplayClip>[];
      for (final file in files) {
        final path = file.path;
        final fileSize = await file.length();
        if ((path == null || path.isEmpty) && fileSize == null) {
          widget.controller.reportError(
            'No se pudo acceder al archivo ${file.name}.',
          );
          return;
        }
        clips.add(
          GameplayClip(
            path: path ?? '',
            filename: file.name,
            sizeBytes: fileSize,
            readStream: path == null ? file.readAsByteStream : null,
          ),
        );
      }
      widget.controller.setClips(clips);
    } catch (exception) {
      widget.controller.reportError(
        'No se pudieron leer los vídeos seleccionados: $exception',
      );
    }
  }

  Future<void> _selectAudioTrack() async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['aac', 'flac', 'm4a', 'mp3', 'ogg', 'wav'],
        webOptions: localFilePickerWebOptions,
      );
      if (file == null) return;
      final path = file.path;
      final fileLength = await file.length();
      if ((path == null || path.isEmpty) && fileLength == null) {
        widget.controller.reportError(
          'No se pudo acceder al archivo musical seleccionado.',
        );
        return;
      }
      await widget.controller.uploadAudioTrack(
        path: path,
        filename: file.name,
        accessToken: widget.accessToken,
        fileStream: path == null ? file.readAsByteStream() : null,
        fileLength: fileLength,
        previewSource: path ?? file.uri.toString(),
      );
    } catch (exception) {
      widget.controller.reportError(
        'No se pudo importar la pista musical: $exception',
      );
    }
  }

  Future<void> _analyze() => widget.controller.analyze(
    accessToken: widget.accessToken,
    platform: widget.platform,
  );

  Future<void> _render() => widget.controller.render(
    accessToken: widget.accessToken,
    platform: widget.platform,
  );

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final busy = widget.isBusy || controller.isBusy;
    final output = widget.platform.outputPreset;
    return Scaffold(
      backgroundColor: const Color(0xFF090B14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090B14),
        leading: IconButton(
          tooltip: 'Volver a los juegos',
          onPressed: busy ? null : widget.onBack,
          icon: const Icon(Icons.arrow_back),
        ),
        title: const Text('ARC RAIDERS · MOMENTOS DESTACADOS'),
        actions: [
          if (MediaQuery.sizeOf(context).width > 650)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Text(
                  widget.user.displayName,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
          TextButton.icon(
            onPressed: busy ? null : widget.onSignOut,
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Salir'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1050),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _header(output),
                  const SizedBox(height: 24),
                  _buildVideoSelection(controller, busy),
                  const SizedBox(height: 16),
                  _buildAudioTrackSection(controller, busy),
                  const SizedBox(height: 16),
                  _buildStatus(controller, busy),
                  if (controller.moments.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _buildMomentReview(controller, busy),
                    const SizedBox(height: 24),
                    _buildTitleAndRender(controller, busy),
                  ],
                  if (controller.renderResult case final result?) ...[
                    const SizedBox(height: 20),
                    _buildRenderResult(result),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(VideoOutputPreset output) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ELIAN DANCE AI  /  ARC RAIDERS',
          style: TextStyle(
            color: Color(0xFF71E1C5),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Tu partida, convertida en mejores momentos.',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Text(
          'Selecciona hasta 10 vídeos, sin límite de duración por clip. '
          'La salida para ${widget.platform.label} será ${output.dimensions} '
          '(${output.ratio}).',
          style: const TextStyle(color: Color(0xFFB8B8CD), fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildVideoSelection(
    GameplayHighlightsController controller,
    bool busy,
  ) {
    return Card(
      color: const Color(0xFF151827),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    '1. Vídeos de origen',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  '${controller.clips.length} / 10',
                  style: const TextStyle(color: Color(0xFFB8B8CD)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Los vídeos largos pueden tardar más en subirse y analizarse.',
              style: TextStyle(color: Color(0xFFB8B8CD)),
            ),
            const SizedBox(height: 14),
            if (controller.clips.isNotEmpty)
              ...controller.clips.asMap().entries.map(
                (entry) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.movie_creation_outlined,
                    color: Color(0xFF71E1C5),
                  ),
                  title: Text(
                    entry.value.filename,
                    style: const TextStyle(color: Colors.white),
                  ),
                  subtitle: Text(
                    entry.value.videoId == null
                        ? _formatSize(entry.value.sizeBytes)
                        : 'Subido y listo para analizar',
                    style: const TextStyle(color: Color(0xFFB8B8CD)),
                  ),
                  trailing: IconButton(
                    tooltip: 'Quitar vídeo',
                    onPressed: busy
                        ? null
                        : () => controller.removeClip(entry.key),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : _selectVideos,
                  icon: const Icon(Icons.video_library_outlined),
                  label: const Text('Seleccionar vídeos'),
                ),
                FilledButton.icon(
                  onPressed: busy || controller.clips.isEmpty ? null : _analyze,
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Analizar momentos'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatus(GameplayHighlightsController controller, bool busy) {
    return Card(
      color: const Color(0xFF151827),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (busy)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(
                Icons.info_outline,
                color: Color(0xFFB6A7FF),
                size: 20,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                controller.status,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioTrackSection(
    GameplayHighlightsController controller,
    bool busy,
  ) {
    final track = controller.selectedAudioTrack;
    return Card(
      color: const Color(0xFF151827),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Audio del montaje',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Añade una canción propia/licenciada o separa la música del '
              'primer clip. La separación puede dejar efectos del juego. En '
              'iPhone, selecciona el archivo desde Archivos (MP3, WAV, M4A, '
              'AAC, FLAC u OGG); Apple Music no se puede importar directamente.',
              style: TextStyle(color: Color(0xFFB8B8CD)),
            ),
            if (track != null) ...[
              const SizedBox(height: 8),
              Text(
                'Pista: ${track.filename}'
                '${track.note == null ? '' : '\n${track.note}'}',
                style: const TextStyle(color: Color(0xFF71E1C5)),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: busy ? null : _selectAudioTrack,
                  icon: const Icon(Icons.library_music_outlined),
                  label: const Text('Elegir canción local'),
                ),
                OutlinedButton.icon(
                  onPressed: busy || controller.clips.isEmpty
                      ? null
                      : () => controller.separateMusic(widget.accessToken),
                  icon: const Icon(Icons.graphic_eq),
                  label: const Text('Separar música (experimental)'),
                ),
                TextButton.icon(
                  onPressed: busy ? null : controller.useOriginalAudio,
                  icon: const Icon(Icons.restore),
                  label: const Text('Conservar audio original'),
                ),
              ],
            ),
            if (track != null)
              AudioAlignmentPicker(
                canAnalyze:
                    controller.clips.isNotEmpty &&
                    controller.selectedMoments.isNotEmpty,
                isBusy: busy,
                localAudioPath: controller.localAudioTrackPath,
                candidates: controller.audioAlignmentCandidates,
                selectedCandidate: controller.selectedAudioAlignmentCandidate,
                onAnalyze: () =>
                    controller.findAudioAlignmentCandidates(widget.accessToken),
                onSelect: controller.selectAudioAlignmentCandidate,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMomentReview(
    GameplayHighlightsController controller,
    bool busy,
  ) {
    return Card(
      color: const Color(0xFF151827),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '2. Revisa y selecciona los momentos',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Los segmentos seleccionados se unirán en un solo montaje. '
              'Comprueba especialmente las risas y las bengalas.',
              style: TextStyle(color: Color(0xFFB8B8CD)),
            ),
            const SizedBox(height: 12),
            for (final note in controller.analysisNotes)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '• $note',
                  style: const TextStyle(color: Color(0xFFFFD18B)),
                ),
              ),
            const Divider(height: 24),
            ...controller.moments.map((moment) {
              final selected = controller.selectedMomentIds.contains(moment.id);
              return CheckboxListTile(
                value: selected,
                onChanged: busy
                    ? null
                    : (value) =>
                          controller.toggleMoment(moment.id, value ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${moment.type.label} · ${_formatTime(moment.startSeconds)}'
                  '–${_formatTime(moment.endSeconds)}',
                  style: const TextStyle(color: Colors.white),
                ),
                subtitle: Text(
                  '${moment.filename} · confianza '
                  '${(moment.confidence * 100).round()}%',
                  style: const TextStyle(color: Color(0xFFB8B8CD)),
                ),
              );
            }),
            Text(
              '${controller.selectedMoments.length} momento(s) seleccionado(s)',
              style: const TextStyle(
                color: Color(0xFF71E1C5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleAndRender(
    GameplayHighlightsController controller,
    bool busy,
  ) {
    return Card(
      color: const Color(0xFF151827),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '3. Título y exportación',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              enabled: !busy,
              maxLength: 100,
              onChanged: controller.updateTitle,
              decoration: const InputDecoration(
                labelText: 'Título sugerido automáticamente',
                helperText: 'Puedes ajustarlo; también se usará en el nombre del archivo.',
                border: OutlineInputBorder(),
              ),
            ),
            if (controller.isRendering) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text(
                'Creando el montaje y la miniatura. No cierres esta ventana.',
                style: TextStyle(color: Color(0xFFB8B8CD)),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: busy || controller.selectedMoments.isEmpty
                  ? null
                  : _render,
              icon: controller.isRendering
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.movie_filter_outlined),
              label: Text(
                controller.isRendering
                    ? 'Creando montaje...'
                    : 'Crear montaje para ${widget.platform.label}',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRenderResult(GameplayRenderResult result) {
    return Card(
      color: const Color(0xFF14332D),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.check_circle, color: Color(0xFF71E1C5)),
                SizedBox(width: 10),
                Text(
                  'Montaje terminado',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _resultLine('Título', result.title),
            _resultLine('Carpeta', result.folder),
            _resultLine('Vídeo', result.relativePath),
            _resultLine('Miniatura', result.thumbnailPath),
            _resultLine(
              'Formato',
              '${result.width} × ${result.height} · ${result.encoder}',
            ),
            if (result.audioAlignment case final alignment?)
              _resultLine('Sincronización', alignment.statusMessage),
            if (result.socialCaption.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Descripción y hashtags para copiar y subir manualmente',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              SelectableText(
                result.socialCaption,
                style: const TextStyle(color: Color(0xFFE2E3EF)),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: result.socialCaption),
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Descripción y hashtags copiados.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copiar descripción'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _resultLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        '$label: $value',
        style: const TextStyle(color: Color(0xFFE2E3EF)),
      ),
    );
  }

  String _formatSize(int? bytes) {
    if (bytes == null) return 'Archivo local';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatTime(double seconds) {
    final totalSeconds = seconds.floor();
    final minutes = totalSeconds ~/ 60;
    final remainingSeconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${remainingSeconds.toString().padLeft(2, '0')}';
  }
}
