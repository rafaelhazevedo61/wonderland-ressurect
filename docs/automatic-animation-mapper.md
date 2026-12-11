# Automatic animation mapper (structural first pass)

Observed in 002h.jma: 216 frames, names 00-1.bmp, 00-2.bmp, 00-3.bmp, 00-4.bmp, 01-1.bmp etc. The paired JXA record contains 80 bytes, with small values and final byte 74. 008_c01.jma has eight packages of two frames and corresponding JXA records ending in 1. These observations do not establish action or direction semantics. Other inspected 002 archives repeat the numbered pattern.

Generate a report:
```powershell
python tools/asset_pipeline/animation_mapper.py tools/output/jma_batch 002h.jma.decoded 0 tools/output/animation-tracks.json
```

The report groups by numeric suffix and sorts by numeric prefix, not physical frame order. No direction labels are guessed. Once a mapping is visually verified, reuse a JSON rules file with keys such as idle_down and values containing track, start, end, fps. Start/end refer to numeric prefixes, inclusive, not manifest indexes. Pass --rules path to generate a profile instead of a report; export using existing --profile option. Rules must be verified for each compatible asset family. No JXA timing interpretation or batch export yet. No original assets committed.
