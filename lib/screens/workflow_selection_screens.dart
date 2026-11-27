import 'package:material_ui/material_ui.dart';

import '../models/workflow_selection.dart';
import '../services/google_auth_service.dart';

class PlatformSelectionScreen extends StatelessWidget {
  const PlatformSelectionScreen({
    required this.user,
    required this.isBusy,
    required this.onSignOut,
    required this.onSelectPlatform,
    super.key,
  });

  final GoogleUser user;
  final bool isBusy;
  final VoidCallback onSignOut;
  final ValueChanged<PublishingPlatform> onSelectPlatform;

  @override
  Widget build(BuildContext context) {
    return _SelectionScaffold(
      user: user,
      isBusy: isBusy,
      onSignOut: onSignOut,
      step: '01 / 02',
      title: '¿Dónde quieres publicar?',
      subtitle: 'Elige el destino y prepararemos el formato de tu proyecto.',
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _PlatformCard(
            label: 'TikTok',
            description:
                'Vertical · ${PublishingPlatform.tikTok.outputPreset.dimensions}',
            icon: Icons.music_note_rounded,
            accent: const Color(0xFF61E6D0),
            onTap: () => onSelectPlatform(PublishingPlatform.tikTok),
          ),
          _PlatformCard(
            label: 'YouTube',
            description:
                'Horizontal · ${PublishingPlatform.youTube.outputPreset.dimensions}',
            icon: Icons.smart_display_rounded,
            accent: const Color(0xFFFF737B),
            onTap: () => onSelectPlatform(PublishingPlatform.youTube),
          ),
          _PlatformCard(
            label: 'Instagram',
            description:
                'Vertical · ${PublishingPlatform.instagram.outputPreset.dimensions}',
            icon: Icons.camera_alt_rounded,
            accent: const Color(0xFFD58CFF),
            onTap: () => onSelectPlatform(PublishingPlatform.instagram),
          ),
        ],
      ),
    );
  }
}

class VideoCategorySelectionScreen extends StatelessWidget {
  const VideoCategorySelectionScreen({
    required this.user,
    required this.platform,
    required this.isBusy,
    required this.onSignOut,
    required this.onBack,
    required this.onSelectCategory,
    super.key,
  });

  final GoogleUser user;
  final PublishingPlatform platform;
  final bool isBusy;
  final VoidCallback onSignOut;
  final VoidCallback onBack;
  final ValueChanged<VideoCategory> onSelectCategory;

  @override
  Widget build(BuildContext context) {
    return _SelectionScaffold(
      user: user,
      isBusy: isBusy,
      onSignOut: onSignOut,
      onBack: onBack,
      step: '02 / 02  ·  ${platform.label}',
      title: '¿Qué tipo de video vas a crear?',
      subtitle: 'Elige el contenido para personalizar tu flujo de edición.',
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _CategoryCard(
            category: VideoCategory.dance,
            description: 'Ritmo, movimiento y seguimiento del rostro',
            icon: Icons.directions_run_rounded,
            accent: const Color(0xFF8A78FF),
            isAvailable: isWorkflowAvailable(platform, VideoCategory.dance),
            onTap: () => onSelectCategory(VideoCategory.dance),
          ),
          _CategoryCard(
            category: VideoCategory.gaming,
            description: 'Momentos destacados y jugadas',
            icon: Icons.sports_esports_rounded,
            accent: const Color(0xFF67D8C0),
            isAvailable: isWorkflowAvailable(platform, VideoCategory.gaming),
            actionLabel: 'Elegir juego',
            onTap: () => onSelectCategory(VideoCategory.gaming),
          ),
          _CategoryCard(
            category: VideoCategory.vlog,
            description: 'Historias, viajes y contenido personal',
            icon: Icons.videocam_rounded,
            accent: const Color(0xFFFFAF70),
            isAvailable: isWorkflowAvailable(platform, VideoCategory.vlog),
            onTap: () => onSelectCategory(VideoCategory.vlog),
          ),
        ],
      ),
    );
  }
}

class GameSelectionScreen extends StatelessWidget {
  const GameSelectionScreen({
    required this.user,
    required this.platform,
    required this.isBusy,
    required this.onSignOut,
    required this.onBack,
    required this.onSelectGame,
    super.key,
  });

  final GoogleUser user;
  final PublishingPlatform platform;
  final bool isBusy;
  final VoidCallback onSignOut;
  final VoidCallback onBack;
  final ValueChanged<GamePreset> onSelectGame;

  @override
  Widget build(BuildContext context) {
    final output = platform.outputPreset;
    return _SelectionScaffold(
      user: user,
      isBusy: isBusy,
      onSignOut: onSignOut,
      onBack: onBack,
      step: '${platform.label}  ·  Videojuegos',
      title: 'Elige un juego',
      subtitle:
          'El proyecto se preparará para ${platform.label} en '
          '${output.dimensions} (${output.ratio}).',
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          _ArcRaidersCard(
            platform: platform,
            onTap: () => onSelectGame(GamePreset.arcRaiders),
          ),
        ],
      ),
    );
  }
}

class _SelectionScaffold extends StatelessWidget {
  const _SelectionScaffold({
    required this.user,
    required this.isBusy,
    required this.onSignOut,
    required this.step,
    required this.title,
    required this.subtitle,
    required this.child,
    this.onBack,
  });

  final GoogleUser user;
  final bool isBusy;
  final VoidCallback onSignOut;
  final String step;
  final String title;
  final String subtitle;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090B14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090B14),
        title: const Text('ELIANDANCE AI'),
        leading: onBack == null
            ? const Icon(Icons.auto_awesome, color: Color(0xFFB6A7FF))
            : IconButton(
                tooltip: 'Volver',
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back),
              ),
        actions: [
          if (MediaQuery.sizeOf(context).width > 650)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Text(
                  user.displayName,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
          TextButton.icon(
            onPressed: isBusy ? null : onSignOut,
            icon: const Icon(Icons.logout, size: 18),
            label: const Text('Salir'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  step.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFFB6A7FF),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFB8B8CD),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 30),
                child,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlatformCard extends StatelessWidget {
  const _PlatformCard({
    required this.label,
    required this.description,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String description;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 320,
      child: Card(
        color: const Color(0xFF151827),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: accent, size: 29),
                ),
                const SizedBox(height: 22),
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: const TextStyle(color: Color(0xFFB8B8CD)),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Text('Elegir plataforma', style: TextStyle(color: accent)),
                    const Spacer(),
                    Icon(Icons.arrow_forward_rounded, color: accent, size: 19),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.description,
    required this.icon,
    required this.accent,
    required this.isAvailable,
    required this.onTap,
    this.actionLabel,
  });

  final VideoCategory category;
  final String description;
  final IconData icon;
  final Color accent;
  final bool isAvailable;
  final VoidCallback onTap;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 320,
      child: Card(
        color: const Color(0xFF151827),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: accent, size: 29),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      category.label,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (!isAvailable)
                    const Chip(
                      label: Text('PRÓXIMAMENTE'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(color: Color(0xFFB8B8CD)),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: isAvailable ? onTap : null,
                  child: Text(
                    isAvailable
                        ? actionLabel ?? 'Abrir editor'
                        : 'Próximamente',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcRaidersCard extends StatelessWidget {
  const _ArcRaidersCard({required this.platform, required this.onTap});

  final PublishingPlatform platform;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final output = platform.outputPreset;
    return SizedBox(
      width: 340,
      child: Card(
        color: const Color(0xFF151827),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 190,
                width: double.infinity,
                child: Semantics(
                  label: 'Ilustración original para ARC RAIDERS',
                  child: const CustomPaint(
                    key: ValueKey('arc-raiders-artwork'),
                    painter: _ArcRaidersArtworkPainter(),
                    child: _ArcRaidersArtworkTitle(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'ARC RAIDERS',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        const Chip(
                          label: Text('LISTO'),
                          visualDensity: VisualDensity.compact,
                          backgroundColor: Color(0xFF1F5C50),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Gameplay para ${platform.label} · ${output.dimensions} · '
                      '${output.ratio}',
                      style: const TextStyle(color: Color(0xFFB8B8CD)),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onTap,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: const Text('Configurar ARC RAIDERS'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArcRaidersArtworkTitle extends StatelessWidget {
  const _ArcRaidersArtworkTitle();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Text(
          'ARC RAIDERS',
          style: TextStyle(
            color: Colors.white,
            fontSize: 23,
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            shadows: [Shadow(color: Colors.black87, blurRadius: 12)],
          ),
        ),
      ),
    );
  }
}

class _ArcRaidersArtworkPainter extends CustomPainter {
  const _ArcRaidersArtworkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF152A3B), Color(0xFF8A4B3F), Color(0xFF171827)],
        ).createShader(bounds),
    );

    final horizon = Offset(size.width * 0.68, size.height * 0.36);
    canvas.drawCircle(
      horizon,
      size.height * 0.19,
      Paint()
        ..shader =
            const RadialGradient(
              colors: [Color(0xFFFFD18B), Color(0xFFE78355), Color(0x00E78355)],
            ).createShader(
              Rect.fromCircle(center: horizon, radius: size.height * 0.2),
            ),
    );

    final orbitPaint = Paint()
      ..color = const Color(0xFFFFD18B).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final factor in [0.28, 0.38, 0.49]) {
      canvas.drawArc(
        Rect.fromCenter(
          center: horizon,
          width: size.width * factor * 2,
          height: size.height * factor * 1.7,
        ),
        -0.5,
        3.7,
        false,
        orbitPaint,
      );
    }

    final ridge = Path()
      ..moveTo(0, size.height * 0.68)
      ..lineTo(size.width * 0.16, size.height * 0.55)
      ..lineTo(size.width * 0.32, size.height * 0.7)
      ..lineTo(size.width * 0.48, size.height * 0.51)
      ..lineTo(size.width * 0.66, size.height * 0.72)
      ..lineTo(size.width * 0.83, size.height * 0.58)
      ..lineTo(size.width, size.height * 0.7)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      ridge,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF263442), Color(0xFF111724)],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
