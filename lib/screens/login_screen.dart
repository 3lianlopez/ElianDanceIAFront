import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../controllers/auth_controller.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({required this.controller, super.key});

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 820;
    return Scaffold(
      backgroundColor: const Color(0xFF080B14),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(-0.75, -0.8),
            radius: 1.25,
            colors: [Color(0xFF252056), Color(0xFF080B14)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: wide
                    ? Row(
                        children: [
                          const Expanded(child: _StudioHero()),
                          const SizedBox(width: 56),
                          SizedBox(width: 390, child: _LoginCard(controller)),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _StudioHero(compact: true),
                          const SizedBox(height: 28),
                          SizedBox(width: 440, child: _LoginCard(controller)),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StudioHero extends StatelessWidget {
  const _StudioHero({this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: compact
              ? MainAxisAlignment.center
              : MainAxisAlignment.start,
          children: [
            const Icon(Icons.auto_awesome, color: Color(0xFFB6A7FF), size: 28),
            const SizedBox(width: 10),
            Text(
              'ELIANDANCE AI',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.2,
              ),
            ),
          ],
        ),
        const SizedBox(height: 34),
        Text(
          'Tus videos.\nTu estilo.\nUn corte perfecto.',
          textAlign: compact ? TextAlign.center : TextAlign.left,
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Un espacio creativo para transformar tus grabaciones '
          'en historias listas para compartir.',
          textAlign: compact ? TextAlign.center : TextAlign.left,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: const Color(0xFFB8B8CD), height: 1.5),
        ),
        const SizedBox(height: 30),
        const _TimelinePreview(),
        const SizedBox(height: 22),
        Wrap(
          alignment: compact ? WrapAlignment.center : WrapAlignment.start,
          spacing: 10,
          runSpacing: 10,
          children: const [
            _FeaturePill(icon: Icons.center_focus_strong, label: 'Seguimiento'),
            _FeaturePill(icon: Icons.graphic_eq, label: 'Ritmo musical'),
            _FeaturePill(
              icon: Icons.movie_creation_outlined,
              label: 'Edición IA',
            ),
          ],
        ),
      ],
    );
  }
}

class _TimelinePreview extends StatelessWidget {
  const _TimelinePreview();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 190,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF111523),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF8A65FF).withValues(alpha: 0.18),
            blurRadius: 40,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.movie, color: Color(0xFFB6A7FF), size: 18),
              const SizedBox(width: 8),
              Text(
                'PROYECTO NUEVO',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: const Color(0xFFB8B8CD),
                  letterSpacing: 1.4,
                ),
              ),
              const Spacer(),
              const Icon(Icons.more_horiz, color: Colors.white54),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Row(
              children: [
                for (final colors in const [
                  [Color(0xFF6D49B8), Color(0xFF31275F)],
                  [Color(0xFFE36D8F), Color(0xFF573F84)],
                  [Color(0xFF2C9FBC), Color(0xFF374A84)],
                  [Color(0xFFE4A85E), Color(0xFF744976)],
                ])
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(right: 7),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(11),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: colors,
                        ),
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white70,
                        size: 28,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.graphic_eq, color: Color(0xFF6BE3C1), size: 17),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6BE3C1), Color(0xFF6377FF)],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFFB6A7FF)),
          const SizedBox(width: 7),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard(this.controller);

  final AuthController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) => Container(
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          color: const Color(0xF0161928),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.video_camera_back_outlined,
              size: 34,
              color: Color(0xFFB6A7FF),
            ),
            const SizedBox(height: 22),
            Text(
              'Entra a tu estudio',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Text(
              kIsWeb
                  ? 'Conéctate al servidor local de tu PC para abrir tus '
                        'perfiles y comenzar a editar.'
                  : 'Inicia sesión con Google para abrir tus perfiles y '
                        'comenzar a editar.',
              style: TextStyle(color: Color(0xFFB8B8CD), height: 1.5),
            ),
            if (controller.error != null || controller.status != null) ...[
              const SizedBox(height: 18),
              Text(
                controller.error ?? controller.status!,
                style: TextStyle(
                  color: controller.error == null
                      ? const Color(0xFFB8B8CD)
                      : const Color(0xFFFF9EAA),
                ),
              ),
            ],
            const SizedBox(height: 26),
            if (kIsWeb)
              _LocalAccessForm(controller: controller)
            else
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: controller.isBusy ? null : controller.signIn,
                  icon: controller.isBusy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.account_circle_outlined),
                  label: Text(
                    controller.isBusy
                        ? 'Conectando...'
                        : 'Continuar con Google',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF8872F7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 18),
            const Text(
              'Tus videos permanecen en tu equipo.',
              style: TextStyle(color: Color(0xFF89899F), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalAccessForm extends StatefulWidget {
  const _LocalAccessForm({required this.controller});

  final AuthController controller;

  @override
  State<_LocalAccessForm> createState() => _LocalAccessFormState();
}

class _LocalAccessFormState extends State<_LocalAccessForm> {
  final TextEditingController _accessCodeController = TextEditingController();

  @override
  void dispose() {
    _accessCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Desde el iPhone, introduce el código que aparece en la ventana '
          'del servidor del PC.',
          style: TextStyle(color: Color(0xFFB8B8CD), height: 1.5),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _accessCodeController,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.go,
          decoration: const InputDecoration(
            labelText: 'Código local del PC',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (_) => _signIn(),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: widget.controller.isBusy ? null : _signIn,
            icon: widget.controller.isBusy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.wifi),
            label: Text(
              widget.controller.isBusy ? 'Conectando...' : 'Conectar al PC',
            ),
          ),
        ),
      ],
    );
  }

  void _signIn() {
    widget.controller.signInWithLocalAccessCode(
      _accessCodeController.text.trim(),
    );
  }
}
