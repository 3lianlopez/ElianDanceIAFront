# ElianDance AI Desktop

Flutter desktop client for the local ElianDance AI video-editing engine.

## App flow

1. Sign in with Google. A valid saved session is restored automatically.
2. Select TikTok, YouTube, or Instagram.
3. Select dance, gaming, or vlog.
4. TikTok + dance opens the current editor. Gaming on TikTok, YouTube, or
   Instagram offers the **ARC RAIDERS** highlight workflow. It accepts up to
   10 clips with no duration cap, lets you review detected moments,
   then creates one montage and a platform-shaped thumbnail. TikTok and
   Instagram export at 1080 × 1920; YouTube exports at 1920 × 1080. Other
   combinations are shown as **Próximamente**. During export, the app shows an
   indeterminate progress bar until the render finishes.

The local detector proposes action from frame motion, possible laughter from
audio characteristics, and enemy-down moments from bright red flares. These
are reviewable candidates, not guaranteed classifications; confirm them before
rendering. Suggested titles use local templates based on the selected moment
types rather than a downloaded generative model. Finished files are stored under
`storage/processed_videos/YYYY-MM-DD/<platform>/`.
Action candidates include approximately 4 seconds before and 20 seconds after
the detected moment, preserving the original gameplay audio. Overlapping
selections from the same source are merged or trimmed before rendering so the
same footage is not repeated. Laughter
candidates include approximately 15 seconds before the detected laugh.
Thumbnails use a neon title treatment with surreal orbital and particle details.
The montage renderer prioritizes speed; faster encoding may produce a somewhat
larger output file.

The dance editor groups nine per-video editing tags into opening, transitions,
camera, music, and look categories. They include motion tracking (enabled by
default), beat-synced glitch and zoom, opening flashes/fades, and color/grain
looks. Bass analysis runs only when its tag is selected. These tags do not
change the ARC RAIDERS highlight workflow.

The dance editor's **Renderizar video final** action asks for an output name
and saves the `.mp4` under `storage/processed_videos/`. After a successful
render, **TikTok Studio** opens the upload page so the user can select the
exported file and publish it manually. The app does not directly publish or
create TikTok drafts; that requires an approved TikTok API integration.

The ARC RAIDERS selection card uses an original abstract illustration rather
than official game key art.

Videos are processed locally. Google sign-in scopes profiles to the local
account; cloud profile synchronization is not implemented.

## MVC structure

- `lib/models/`: workflow selections and typed API response models.
- `lib/screens/` (views): login, workflow selection, video editing, and profile
  screens, plus the ARC RAIDERS highlight review; widgets render state and
  forward user actions.
- `lib/controllers/`: authentication, navigation workflow, editing, and profile
  state/operations, including batch highlight state.
- `lib/services/`: Google OAuth, profile API, and video-engine API integration,
  including highlight analysis and rendering requests.
- `lib/core/`: shared application configuration.

The FastAPI backend remains separated into API route controllers, editor and
analysis services, and local persistence.

## Run and validate

Start the FastAPI engine from `ai_engine` first:

```powershell
.\.venv311\Scripts\python.exe -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

Then run the desktop client from this directory:

```powershell
flutter run -d windows
```

## Abrir la app desde un iPhone en la red local

Conecta el PC y el iPhone a la misma red Wi-Fi. Desde PowerShell, en la carpeta
principal del proyecto, ejecuta:

```powershell
.\run_local.ps1
```

El script compila la interfaz web y arranca el motor en el PC. La ventana
mostrará la dirección local que debes abrir en Safari y un código de acceso
temporal que debes introducir en la app. Si Windows Firewall pregunta, permite
el acceso solo en redes privadas. Mantén la ventana abierta y el PC encendido
mientras editas; el código cambia al reiniciar el servidor. No configures
redirección de puertos del router ni compartas el código fuera de tu Wi-Fi.
La conexión local usa HTTP; úsala solo en una red privada de confianza, no en
una Wi-Fi pública. Por seguridad, si recargas Safari tendrás que volver a
introducir el código.

Run Flutter checks from this directory:

```powershell
flutter analyze
flutter test
```
# ElianDanceIAFront
