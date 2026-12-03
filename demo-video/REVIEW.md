# Main video review

The existing 15-second, 2560 × 1440, 120 fps demo now uses two short orbit drags, with still holds during inspection. It shows a material, a mesh, wireframe, dark and light appearance, orthographic projection, and Neutral → Field → Studio lighting.

Cursor targets are measured in app coordinates, accounting for the presentation scale. All 13 click positions were checked against their target bounds. The cursor is drawn after timeline children update, so frame seeking uses the current position.

Verification: Renderer build passed; JavaScript syntax and diff whitespace checks passed; HyperFrames check passed with zero runtime, layout, or contrast errors. Existing composition structure warnings remain: this is one continuous app scene with deliberately nested controls and reused icons. No sound was added to this 15-second silent demo.

The weakest section is the compact succession of lighting choices near the end. The environment popover and still camera make the changes visible without extending the existing runtime. The interface details are intended for the desktop-sized main video; they are small on a phone.

Final footage reviewed in snapshots: dark canvas, orthographic projection, Field and Studio lighting, material and mesh panels, and both orbit holds. The encoder now composites the transparent model over the matching dark background during dark mode.

## Finder videos

The three user-supplied models are retained in `models/`; `finder-models.sh` generates their thumbnails and footage through the same Metal renderer. Thumbnails show all three models. Quick Look steps through keyboard → hat → punsch roll, with its Finder selection, title, and model synchronized. It keeps the light rounded toolbar based on the supplied screenshot. The Finder preview pane steps through the same three files on matching cursor clicks at 1 and 2 seconds. Its former Open/Cancel dialog footer is replaced by Finder's item count.

All four compositions pass HyperFrames checks with zero errors. The three standalone Finder compositions were checked in isolated preview copies with only asset paths rebased; their source remains in `compositions/`. All rendered models and the selection states were visually inspected. Their existing 800 × 508 layout and silent looping lengths remain unchanged. The Quick Look overlay intentionally covers file names in the Finder window behind it.

Delivery exports regenerated and verified after the request to optimize README media. The four README WebP animations total 1,541,796 bytes; the linked 1600 × 900, 30 fps MP4 is 541,179 bytes. Every WebP frame was decoded and total durations match 15 / 4 / 3 / 3 seconds. Export settings retain these smaller dimensions and frame rates, with a 5 MiB main-animation budget and 1 MiB budget for each Finder animation. Finder animations use lossless WebP to preserve flat UI surfaces; the main animation uses lossy WebP. The model source footage uses quarter-second keyframes and is about 6.2 MiB. Preview copies of the three standalone compositions are review surfaces; production edits belong in `compositions/`.
