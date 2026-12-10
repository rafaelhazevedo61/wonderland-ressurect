# Character Animation Builder

Run the existing viewer and open /animation. Choose source/package, use previous/next and range controls to inspect frames. Select idle direction and save the current nonempty frame; select walk direction and save a visually verified interval. FPS applies per slot. Download profile, or reload a saved profile to edit. Preview ranges using existing Play controls. Slots may come from different packages. Direction identification is manual, not inferred from JXA.

```powershell
python tools/asset_pipeline/export_godot.py tools/output/jma_batch client hero --profile "$env:USERPROFILE\Downloads\hero-profile.json"
```

Use a new character ID to avoid overwriting demo. F5, choose hero, enable movement. Idle freezes frame zero; only exact directional walk plays. Missing walk uses a static pose, which may not match direction if no matching asset exists. Preview mode still loops selected animations intentionally. No original assets committed. Runtime/browser tests pending.
