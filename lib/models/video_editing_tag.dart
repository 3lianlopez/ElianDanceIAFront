enum VideoEditingCategory {
  opening('Inicio y gancho'),
  transitions('Transiciones'),
  camera('Cámara y movimiento'),
  music('Música y ritmo'),
  look('Color y textura');

  const VideoEditingCategory(this.label);

  final String label;
}

enum VideoEditingTag {
  motionTracking(
    'motion_tracking',
    'Seguimiento de movimiento',
    'Mantiene al bailarín dentro del encuadre.',
    VideoEditingCategory.camera,
  ),
  glitch(
    'glitch',
    'Glitch sincronizado',
    'Añade breves destellos digitales en beats seleccionados.',
    VideoEditingCategory.transitions,
  ),
  bassZoom(
    'bass_zoom',
    'Zoom con bajos',
    'Acerca la imagen brevemente cuando destacan los bajos.',
    VideoEditingCategory.music,
  ),
  introFlash(
    'intro_flash',
    'Flash de apertura',
    'Añade un destello breve al inicio para captar la atención.',
    VideoEditingCategory.opening,
  ),
  introFade(
    'intro_fade',
    'Entrada desde negro',
    'Revela el video suavemente durante los primeros 0,35 segundos.',
    VideoEditingCategory.opening,
  ),
  flashTransitions(
    'flash_transitions',
    'Flash en los cortes',
    'Marca cada cambio de segmento con un destello corto.',
    VideoEditingCategory.transitions,
  ),
  beatFlash(
    'beat_flash',
    'Flash en los beats',
    'Sincroniza destellos sutiles con cada cuarto beat.',
    VideoEditingCategory.music,
  ),
  cinematicColor(
    'cinematic_color',
    'Color cinematográfico',
    'Realza ligeramente el contraste y la saturación.',
    VideoEditingCategory.look,
  ),
  filmGrain(
    'film_grain',
    'Grano de película',
    'Agrega una textura de grano sutil al video.',
    VideoEditingCategory.look,
  );

  const VideoEditingTag(
    this.apiValue,
    this.label,
    this.description,
    this.category,
  );

  final String apiValue;
  final String label;
  final String description;
  final VideoEditingCategory category;
}
