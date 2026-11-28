# Seismic ripple sharpness (#906)

Daniel reported blurry Seismic lines. The existing 128px SpriteU sheet is stretched across 1280/1920 world pixels, magnifying a one-pixel stroke to 10/15px. Filtering softens the enlarged strokes. The separately drawn outer edge does not have this issue.

In progress: reuse the approved SpriteU ripple geometry/color/frame timing but draw the inner strokes at fixed world-space width. Show actual before/after before committing visual changes. No detection/balance changes. Independent exact-head review and green checks before merge.
