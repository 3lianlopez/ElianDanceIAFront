import 'dart:async';
import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';

import '../controllers/profile_controller.dart';
import '../models/editing_profile.dart';
import '../services/profile_service.dart';

class ProfilesPage extends StatefulWidget {
  const ProfilesPage({
    required this.baseUri,
    required this.accessToken,
    super.key,
  });

  final Uri baseUri;
  final String accessToken;

  @override
  State<ProfilesPage> createState() => _ProfilesPageState();
}

class _ProfilesPageState extends State<ProfilesPage> {
  late final ProfileController _controller = ProfileController(
    service: ProfileService(
      baseUri: widget.baseUri,
      accessToken: widget.accessToken,
    ),
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadProfiles() {
    return _controller.load();
  }

  Future<void> _editProfile([EditingProfile? profile]) async {
    final nameController = TextEditingController(text: profile?.name ?? '');
    final descriptionController = TextEditingController(
      text: profile?.description ?? '',
    );
    final formKey = GlobalKey<FormState>();
    var faceTracking = profile?.settings.faceTracking ?? true;
    var preserveFullBody = profile?.settings.preserveFullBody ?? true;
    var smoothingSigma = profile?.settings.smoothingSigmaSeconds ?? 0.2;

    final draft = await showDialog<_ProfileDraft>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(profile == null ? 'Nuevo perfil' : 'Editar perfil'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameController,
                      autofocus: true,
                      maxLength: 64,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del perfil',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Escribe un nombre.';
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: descriptionController,
                      maxLength: 280,
                      decoration: const InputDecoration(
                        labelText: 'Descripción',
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Seguir el rostro'),
                      value: faceTracking,
                      onChanged: (value) {
                        setDialogState(() => faceTracking = value);
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Conservar el cuerpo completo'),
                      value: preserveFullBody,
                      onChanged: (value) {
                        setDialogState(() => preserveFullBody = value);
                      },
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Suavidad: ${smoothingSigma.toStringAsFixed(2)} s',
                      ),
                    ),
                    Slider(
                      min: 0.1,
                      max: 0.4,
                      divisions: 15,
                      value: smoothingSigma,
                      label: '${smoothingSigma.toStringAsFixed(2)} s',
                      onChanged: (value) {
                        setDialogState(() => smoothingSigma = value);
                      },
                    ),
                    const Text(
                      'Más suavidad reduce los pequeños saltos del encuadre.',
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  _ProfileDraft(
                    name: nameController.text.trim(),
                    description: descriptionController.text.trim(),
                    settings: EditingProfileSettings(
                      faceTracking: faceTracking,
                      preserveFullBody: preserveFullBody,
                      smoothingWindowSeconds: max(0.35, smoothingSigma * 1.5),
                      smoothingSigmaSeconds: smoothingSigma,
                    ),
                  ),
                );
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    descriptionController.dispose();
    if (draft == null) return;

    await _controller.save(
      id: profile?.id,
      name: draft.name,
      description: draft.description,
      settings: draft.settings,
    );
    _showControllerError();
  }

  Future<void> _activateProfile(EditingProfile profile) async {
    await _controller.activate(profile.id);
    _showControllerError();
  }

  Future<void> _deleteProfile(EditingProfile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar perfil'),
        content: Text('¿Quieres eliminar «${profile.name}»?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await _controller.delete(profile.id);
    _showControllerError();
  }

  void _showControllerError() {
    final error = _controller.error;
    if (!mounted || error == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('No se pudo guardar el perfil: $error')),
    );
  }

  Widget _profileCard(EditingProfile profile) {
    final settings = profile.settings;
    final details = [
      settings.faceTracking ? 'Seguimiento del rostro' : 'Seguimiento corporal',
      if (settings.preserveFullBody) 'Prioridad: cuerpo completo',
      'Suavidad: ${settings.smoothingSigmaSeconds.toStringAsFixed(2)} s',
    ].join(' · ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(profile.isActive ? Icons.check_circle : Icons.movie_edit),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    profile.name,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (profile.isActive) const Chip(label: Text('Activo')),
              ],
            ),
            if (profile.description.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(profile.description),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(details),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                if (!profile.isActive)
                  TextButton(
                    onPressed: () => _activateProfile(profile),
                    child: const Text('Usar perfil'),
                  ),
                TextButton(
                  onPressed: () => _editProfile(profile),
                  child: const Text('Editar'),
                ),
                TextButton(
                  onPressed: () => _deleteProfile(profile),
                  child: const Text('Eliminar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Perfiles de edición')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _controller.isLoading || _controller.isBusy
              ? null
              : () => _editProfile(),
          icon: const Icon(Icons.add),
          label: const Text('Crear perfil'),
        ),
        body: _controller.isLoading
            ? const Center(child: CircularProgressIndicator())
            : _controller.error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_controller.error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _loadProfiles,
                        child: const Text('Reintentar'),
                      ),
                    ],
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                children: [
                  const Text(
                    'Cada perfil guarda sus propios ajustes de edición. '
                    'El perfil activo se aplicará a los próximos planes y renders.',
                  ),
                  const SizedBox(height: 12),
                  ..._controller.profiles.map(_profileCard),
                ],
              ),
      ),
    );
  }
}

class _ProfileDraft {
  const _ProfileDraft({
    required this.name,
    required this.description,
    required this.settings,
  });

  final String name;
  final String description;
  final EditingProfileSettings settings;
}
