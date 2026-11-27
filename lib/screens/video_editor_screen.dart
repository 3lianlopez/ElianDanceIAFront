import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../controllers/video_editor_controller.dart';
import '../core/app_config.dart';
import '../core/file_picker_web_options.dart';
import '../models/video_editing_tag.dart';
import '../models/workflow_selection.dart';
import '../services/google_auth_service.dart';
import '../widgets/audio_alignment_picker.dart';
import 'profiles_page.dart';

class VideoEditorScreen extends StatelessWidget {
  const VideoEditorScreen({
    required this.user,
    required this.accessToken,
    required this.controller,
    required this.isBusy,
    required this.onSignOut,
    required this.onBack,
    required this.platformLabel,
    required this.categoryLabel,
    required this.workflowId,
    required this.outputPreset,
    this.gamePreset,
    super.key,
  });

  final GoogleUser user;
  final String accessToken;
  final VideoEditorController controller;
  final bool isBusy;
  final VoidCallback onSignOut;
  final VoidCallback onBack;
  final String platformLabel;
  final String categoryLabel;
  final String workflowId;
  final VideoOutputPreset outputPreset;
  final GamePreset? gamePreset;

  Future<void> _pickVideo(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.video,
        webOptions: localFilePickerWebOptions,
      );
      if (file == null) return;
      final path = file.path;
      final fileLength = await file.length();
      if (path == null && fileLength == null) {
        controller.reportError(
          'No se pudo leer la ruta del vídeo seleccionado.',
        );
        return;
      }
      await controller.importVideo(
        path,
        file.name,
        fileStream: path == null ? file.readAsByteStream() : null,
        fileLength: fileLength,
      );
    } catch (error) {
      controller.reportError('No se pudo importar el vídeo: $error');
    }
  }

  void _openProfiles(BuildContext context) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => ProfilesPage(
          baseUri: AppConfig.apiBaseUri,
          accessToken: accessToken,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final isWorking = isBusy || controller.isBusy;
        return Scaffold(
          backgroundColor: const Color(0xFF090B14),
          appBar: AppBar(
            backgroundColor: const Color(0xFF090B14),
            leading: IconButton(
              tooltip: 'Volver a tipos de video',
              onPressed: isWorking ? null : onBack,
              icon: const Icon(Icons.arrow_back),
            ),
            title: Text(
              '$platformLabel  ·  ${gamePreset?.title ?? categoryLabel}',
            ),
            actions: [
              if (gamePreset == null)
                TextButton.icon(
                  onPressed: isWorking ? null : () => _openProfiles(context),
                  icon: const Icon(Icons.tune),
                  label: const Text('Perfiles'),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Center(
                  child: Text(
                    user.displayName,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                onPressed: isWorking ? null : onSignOut,
                icon: const Icon(Icons.logout),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1050),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tu estudio de edición',
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hola, ${user.displayName}. Importa un clip y prepara '
                      'una edición para $platformLabel.',
                      style: const TextStyle(
                        color: Color(0xFFB8B8CD),
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Salida: ${outputPreset.dimensions} · ${outputPreset.ratio}'
                      '${gamePreset == null ? '' : ' · fondo desenfocado'}',
                      style: const TextStyle(color: Color(0xFFB6A7FF)),
                    ),
                    const SizedBox(height: 24),
                    _ImportCard(
                      hasVideo: controller.lastVideoId != null,
                      isBusy: controller.isBusy,
                      onImport: () => _pickVideo(context),
                    ),
                    const SizedBox(height: 18),
                    _EditorActions(
                      controller: controller,
                      accessToken: accessToken,
                      workflowId: workflowId,
                      isGameplay: gamePreset != null,
                      isBusy: controller.isBusy,
                      hasVideo: controller.lastVideoId != null,
                    ),
                    const SizedBox(height: 18),
                    _StatusCard(
                      message: controller.status,
                      isBusy: controller.isBusy,
                      hasCaption: controller.socialCaption?.isNotEmpty ?? false,
                      hasRenderedVideo: controller.hasRenderedVideo,
                      onOpenTikTok: () => _openTikTokStudio(context),
                      onCopyCaption: controller.socialCaption == null
                          ? null
                          : () async {
                              await Clipboard.setData(
                                ClipboardData(text: controller.socialCaption!),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Descripción y hashtags copiados.',
                                    ),
                                  ),
                                );
                              }
                            },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openTikTokStudio(BuildContext context) async {
    try {
      final opened = await launchUrl(
        Uri.https('www.tiktok.com', '/tiktokstudio/upload'),
        mode: LaunchMode.externalApplication,
      );
      if (context.mounted && !opened) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo abrir TikTok Studio.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo abrir TikTok Studio: $error')),
        );
      }
    }
  }
}

class _ImportCard extends StatelessWidget {
  const _ImportCard({
    required this.hasVideo,
    required this.isBusy,
    required this.onImport,
  });

  final bool hasVideo;
  final bool isBusy;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF151827),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFF8A78FF).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.video_file_outlined,
                color: Color(0xFFB6A7FF),
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Empieza con un video',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Tu archivo se procesa localmente en este equipo.',
                    style: TextStyle(color: Color(0xFFB8B8CD)),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              onPressed: isBusy ? null : onImport,
              icon: const Icon(Icons.add),
              label: Text(hasVideo ? 'Cambiar video' : 'Importar video'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorActions extends StatelessWidget {
  const _EditorActions({
    required this.controller,
    required this.accessToken,
    required this.workflowId,
    required this.isGameplay,
    required this.isBusy,
    required this.hasVideo,
  });

  final VideoEditorController controller;
  final String accessToken;
  final String workflowId;
  final bool isGameplay;
  final bool isBusy;
  final bool hasVideo;

  Future<void> _renderFinal(BuildContext context) async {
    final sourceName = controller.lastVideoFilename ?? 'elian_dance_final';
    final initialName = sourceName.replaceFirst(RegExp(r'\.[^.]+$'), '');
    final outputName = await showDialog<String>(
      context: context,
      builder: (_) => _FinalRenderNameDialog(initialName: initialName),
    );
    if (outputName == null || !context.mounted) return;
    await controller.renderDraft(
      accessToken,
      workflowId,
      outputName: outputName,
    );
  }

  Future<void> _pickAudioTrack() async {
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
        controller.reportError('No se pudo leer la ruta de la pista musical.');
        return;
      }
      await controller.uploadAudioTrack(
        path,
        file.name,
        accessToken,
        fileStream: path == null ? file.readAsByteStream() : null,
        fileLength: fileLength,
        previewSource: path ?? file.uri.toString(),
      );
    } catch (error) {
      controller.reportError('No se pudo importar la pista musical: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF151827),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Herramientas de edición',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            if (!isGameplay) ...[
              const Text(
                'Etiquetas de edición',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Elige los efectos que se aplicarán a este vídeo.',
                style: TextStyle(color: Color(0xFFB8B8CD)),
              ),
              const SizedBox(height: 10),
              for (final category in VideoEditingCategory.values) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 4),
                  child: Text(
                    category.label,
                    style: const TextStyle(
                      color: Color(0xFFB6A7FF),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: VideoEditingTag.values
                      .where((tag) => tag.category == category)
                      .map(
                        (tag) => Tooltip(
                          message: tag.description,
                          child: FilterChip(
                            key: ValueKey('editing-tag-${tag.apiValue}'),
                            label: Text(tag.label),
                            selected: controller.selectedEditingTags.contains(
                              tag,
                            ),
                            onSelected: isBusy
                                ? null
                                : (selected) =>
                                      controller.setEditingTag(tag, selected),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
              const SizedBox(height: 18),
            ],
            const Text(
              'Audio de salida',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Puedes sustituir el audio original por una pista propia/licenciada '
              'o probar la separación local experimental. En iPhone, elige un '
              'archivo de audio desde Archivos (MP3, WAV, M4A, AAC, FLAC u OGG); '
              'las canciones de Apple Music no se pueden importar directamente.',
              style: TextStyle(color: Color(0xFFB8B8CD)),
            ),
            if (controller.selectedAudioTrack case final track?) ...[
              const SizedBox(height: 8),
              Text(
                'Pista: ${track.filename}'
                '${track.note == null ? '' : '\n${track.note}'}',
                style: const TextStyle(color: Color(0xFF71E1C5)),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: isBusy ? null : _pickAudioTrack,
                  icon: const Icon(Icons.library_music_outlined),
                  label: const Text('Elegir canción local'),
                ),
                OutlinedButton.icon(
                  onPressed: isBusy || !hasVideo
                      ? null
                      : () => controller.separateMusic(accessToken),
                  icon: const Icon(Icons.graphic_eq),
                  label: const Text('Separar música (experimental)'),
                ),
                TextButton.icon(
                  onPressed: isBusy ? null : controller.useOriginalAudio,
                  icon: const Icon(Icons.restore),
                  label: const Text('Conservar audio original'),
                ),
              ],
            ),
            if (controller.selectedAudioTrack != null)
              AudioAlignmentPicker(
                canAnalyze: hasVideo,
                isBusy: isBusy,
                localAudioPath: controller.localAudioTrackPath,
                candidates: controller.audioAlignmentCandidates,
                selectedCandidate: controller.selectedAudioAlignmentCandidate,
                onAnalyze: () =>
                    controller.findAudioAlignmentCandidates(accessToken),
                onSelect: controller.selectAudioAlignmentCandidate,
              ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: isBusy ? null : controller.checkServer,
                  icon: const Icon(Icons.health_and_safety_outlined),
                  label: const Text('Comprobar servidor'),
                ),
                OutlinedButton.icon(
                  onPressed: isBusy || !hasVideo
                      ? null
                      : controller.readMetadata,
                  icon: const Icon(Icons.info_outline),
                  label: const Text('Metadatos'),
                ),
                if (!isGameplay)
                  OutlinedButton.icon(
                    onPressed: isBusy || !hasVideo
                        ? null
                        : controller.analyzeDance,
                    icon: const Icon(Icons.directions_run),
                    label: const Text('Analizar movimiento'),
                  ),
                OutlinedButton.icon(
                  onPressed: isBusy || !hasVideo
                      ? null
                      : controller.analyzeMusic,
                  icon: const Icon(Icons.graphic_eq),
                  label: const Text('Analizar música'),
                ),
                FilledButton.tonalIcon(
                  onPressed: isBusy || !hasVideo
                      ? null
                      : () =>
                            controller.createEditPlan(accessToken, workflowId),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('Crear plan de edición'),
                ),
                FilledButton.icon(
                  onPressed: isBusy || !hasVideo
                      ? null
                      : () => _renderFinal(context),
                  icon: const Icon(Icons.movie_creation_outlined),
                  label: const Text('Renderizar video final'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.message,
    required this.isBusy,
    required this.hasCaption,
    required this.hasRenderedVideo,
    required this.onOpenTikTok,
    required this.onCopyCaption,
  });

  final String message;
  final bool isBusy;
  final bool hasCaption;
  final bool hasRenderedVideo;
  final VoidCallback onOpenTikTok;
  final VoidCallback? onCopyCaption;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF151827),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isBusy)
              const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              const Icon(Icons.info_outline, color: Color(0xFFB6A7FF)),
            const SizedBox(width: 12),
            Expanded(
              child: SelectableText(
                message,
                style: const TextStyle(color: Color(0xFFD8D8E5), height: 1.5),
              ),
            ),
            if (hasCaption)
              IconButton(
                tooltip: 'Copiar descripción y hashtags',
                onPressed: onCopyCaption,
                icon: const Icon(Icons.copy, color: Color(0xFFB6A7FF)),
              ),
            if (hasRenderedVideo)
              OutlinedButton.icon(
                onPressed: onOpenTikTok,
                icon: const Icon(Icons.open_in_new),
                label: const Text('TikTok Studio'),
              ),
          ],
        ),
      ),
    );
  }
}

class _FinalRenderNameDialog extends StatefulWidget {
  const _FinalRenderNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_FinalRenderNameDialog> createState() => _FinalRenderNameDialogState();
}

class _FinalRenderNameDialogState extends State<_FinalRenderNameDialog> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Renderizar vídeo final'),
      content: TextField(
        controller: _nameController,
        autofocus: true,
        maxLength: 100,
        decoration: const InputDecoration(
          labelText: 'Nombre del archivo',
          helperText: 'Se guardará como .mp4 en la carpeta de exportación.',
        ),
        onSubmitted: (value) {
          if (value.trim().isNotEmpty) {
            Navigator.of(context).pop(value.trim());
          }
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _nameController,
          builder: (context, value, _) => FilledButton.icon(
            onPressed: value.text.trim().isEmpty
                ? null
                : () => Navigator.of(context).pop(value.text.trim()),
            icon: const Icon(Icons.movie_creation_outlined),
            label: const Text('Renderizar'),
          ),
        ),
      ],
    );
  }
}
