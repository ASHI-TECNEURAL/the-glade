# The Glade

Flutter + Flame Glade scene with authenticated Kipp/KI text chat. The Home card
and expanded conversation share one chat controller, draft and response stream.
The other footer destinations remain blurred Coming Soon screens.

## Configuration

Copy `.env.example` to `.env` on a new checkout. Configure public service roots:

```dotenv
BACKEND_URL=http://localhost:6050
AGENTS_API_URL=http://localhost:8000
```

`BACKEND_URL` serves login, session validation and logout. `AGENTS_API_URL` serves
system Kipp discovery, conversations, streaming replies and cancellation. Keep
both services in the same environment; their authentication must already be
configured to accept the same member session. Local backend CORS must allow the
Flutter web origin. For a deployed HTTPS app, use HTTPS API URLs.

`.env` is ignored by Git, but is bundled into the Flutter application. Store only
public URLs here, never credentials, integration keys or model API keys. A build
pipeline must supply this file before building. Changes require restarting or
rebuilding the app.

## Running your existing app

Use your existing Flutter terminal; do not start a second instance. This update
adds dependencies and a bundled `.env`, so stop and relaunch your own Flutter
process after `flutter pub get`:

```bash
flutter run -d chrome --web-port=36373
```

A stable port keeps the same browser storage origin between runs. Sign in with an
existing account in the configured backend. Account creation is not included.

## Chat and sessions

- Login uses the existing `/login` contract. Only the returned session token is
  stored with `flutter_secure_storage`, under an app/environment-specific key;
  passwords are not persisted. On web, storage requires localhost or HTTPS.
- Startup validates a saved token with `/is-auth`. Missing, unreadable or expired
  sessions show the login form directly. A validation connection failure keeps
  the form available with an inline retry option. Settings includes Sign out.
- Kipp is discovered through `/api/agents/ally`, with the public agent catalog as
  a fallback. IDs, wallets and permissions are not fabricated or hardcoded.
- The latest 40 saved messages load initially; older messages can be loaded in
  the expanded conversation. This is the existing Kipp conversation for the
  signed-in wallet, so it is shared with other clients using that environment.
- Messages use `/api/chatmessages/stream` with the member bearer token, wallet,
  presence ID, unique client turn ID, chat context and optional clarification
  reply. Markdown, suggested replies and ordinary clarification choices render
  in both views. Free-text clarification answers retain the decision ID.
- Stop calls the backend cancellation endpoint. Interrupted responses attempt
  bounded trace recovery and then reload the saved answer; they are never
  automatically resent. If completion is uncertain, Refresh or Stop is required
  before sending again. Expiration preserves the in-memory draft only when the
  same account signs back in during this app session.

Uploads, microphone recording, account creation, detailed action/planner cards
and navigation actions from clarification cards are not implemented. Replies
with additional cards indicate that their details can be viewed in Kiduna.
The backend remains responsible for routing, authorization and tool consent.

## Structure

- `lib/core`: public URL configuration and JSON API client.
- `lib/features/auth`: login screen and session lifecycle.
- `lib/features/chat`: API/SSE connection, conversation state, message rendering
  and scrollable history.
- `lib/design_system`: shared theme, colors, typography, spacing and controls.
- `lib/game/glade_game.dart`: artwork and ambient motion.
- `lib/features/glade`: responsive Home layout and reusable controls.

Flutter controls overlay a stable Flame game. Still presence and device
reduced-motion preferences stop motion. Chat controls remain available if scene
artwork fails. Text supports scaling, scrolling and keyboard resizing.

No backend requests, browser tests or test suites were run for this integration.
Existing layout test fixtures were adapted to the injected chat controller;
no new test cases were added. Static analysis is separate from runtime testing.

## Assets

Glade artwork and logo were copied from the supplied
`Kipp-Glade-Complete-v0.1.0/kipp-glade-launch` kit. The four Kipp images are shared
pose/blink frames, not a full expression rig. Images and fonts load locally.
Noto Sans and Liberation Serif license files are in `assets/fonts`. Kit artwork
retains its original ownership and rights.
