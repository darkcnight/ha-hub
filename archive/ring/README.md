# Ring style (archived)

The Ring layout (light ring dial with a centre "all lights" circle) was tried during the
live check and dropped. These files are kept for reference and are not packaged.
The ring geometry helpers (`ringSegments`, `hitTest`, `angleToFraction`, ...) still live in
`contents/ui/frosted/brightness.js` with their node tests in `tests/js/ring.test.js`.

To revive it: move the `.qml` files back to `contents/ui/frosted/` and the `tst_*.qml`
files to `tests/qml/`, restore the `ringComp` branch in `FrostedView.qml`, and add "Ring"
back to the Style ComboBox in `settings/ConfigDashboard.qml`.

Ring also uses `GlassChip.qml` (header chips and action buttons) and `GlassPanel.warmth`
(the amber tint), both still in `contents/ui/frosted/`. Keep them if you plan to revive Ring.
