# Bundled Kipp expressions

Source: Kipp Expressions Kit v0.1.0 (2026-12-10), `catalog/` and `studio/assets/`. Artwork is copied unmodified; its original usage rights apply.

`catalog.json` matches the backend's `seed/expressions/expression-catalog.json`, with an extra `catalogHash` field for compatibility. It contains 100 expression directions, 300 recipes, ten shared poses and eleven motion presets. The five image files are the four whole-pose WebP images and one PNG atlas containing six independent poses. Atlas cells are not consecutive animation frames.

The Flame renderer combines these poses with whole-body movement, transitions and companions for expressions 98–100. It provides the kit's illustrated previews; independent eyes/mouth/ears/tail rigs and lip sync are not included.

The chat completion's `expression` metadata supplies `id`, `catalogVersion`, optional `catalogHash`, and `intensity` (0.3, 0.65 or 1.0). Metadata is also read from saved history. Unknown versions, hashes, IDs, missing metadata or unavailable artwork use calm/local fallback without interrupting chat. No remote asset URL or code is evaluated.

While a reply is streaming, the local lifecycle cue is thinking, then explaining when text arrives. Completion replaces that cue with the contextual selection for eight seconds, then returns to calm presence. Duplicate updates do not restart playback. Cancellation clears the cue; only the latest answer drives the scene. Existing Still presence and device reduced-motion behavior remain respected; no new settings screen is added.

Update this catalog and the backend together for a new version. Backend startup automatically imports its catalog; there is no client seed command. New bundled assets require restarting your existing Flutter run after pulling the change. This implementation was statically checked only; the app was not launched and no browser testing or test cases were added.
