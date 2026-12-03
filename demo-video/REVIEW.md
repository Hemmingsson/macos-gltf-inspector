# Video review

The main video uses the installed macOS Sonoma wallpaper. The main 15-second demo shows a complete, steady vehicle rotation. A fixed camera distance fits every angle. A temporary staging copy translates the vehicle horizontally to the floor origin, centering the polar grid beneath it without changing the supplied file. The projected model bounds are centered inside the canvas between the panes; the measured maximum normalized centering error is recorded in `model-metrics.json`. The light canvas uses a heavily tinted, blurred wallpaper backdrop shared by the footage and the top controls; both sample the same 1488 × 1440 image, with the footage starting 104 pixels below its top. RGB compositing preserves the intended light tint before H.264 conversion. The source is 1488 × 1336 at 60 fps; README delivery uses 30 fps MP4 and 15 fps WebP.

The app chrome follows the saved real-app screenshots and the SwiftUI toolbar components: backdrop swatches and Floor; Shaded and Lighting in one island; Projection, field of view, and zoom; Open in. Controls use the repository's drawn SVG assets. The Lighting popover includes exposure, environment rotation, environment choices, and tone mapping. There is no invented appearance toolbar button: light and dark appearances are editorial cuts. The outliner uses the source model’s 17 node names and the first visible material rows. Pane spacing, document identity, material text, validation glyph, six-ended orientation gizmo, dimensions, and zoom readout follow the app's conventions and model data.

The gizmo mirrors `NavigationGizmoLayout`: 24-point axes, 7/5-point positive/negative radii, 0.85 inactive scale, 1.25-point strokes, and back-to-front ball ordering. It follows the same camera rotation as the model.

All 11 click positions were checked against their targets and clipping bounds immediately before each click; every target was visible. HyperFrames runtime, layout, and contrast checks pass. Snapshots at multiple angles, dark appearance, orthographic projection, and the lighting popover were inspected. The updated app was built and opened with Lumen Studio on datorn. Its window capture was inspected: the subdued canvas continues behind the top controls without a separate toolbar strip. All eight SceneInteractionComponentTests passed, and the fixture logged one open start, open ready and canvas ready without state-update warnings.

The weakest section is the compact succession of lighting choices near the end. The environment popover makes the changes visible without extending the existing runtime. The interface details are intended for the desktop-sized main video; they are small on a phone.

## Finder videos

The three user-supplied models are retained in `models/`; `finder-models.sh` generates their thumbnails and footage through the same Metal renderer. Thumbnails show all three models. Quick Look steps through keyboard → hat → punsch roll, with its Finder selection, title, and model synchronized. It keeps the light rounded toolbar based on the supplied screenshot. The Finder preview pane steps through the same three files on matching cursor clicks at 1 and 2 seconds. Its former Open/Cancel dialog footer is replaced by Finder's item count.

All three Finder compositions pass HyperFrames checks. They were checked in isolated preview copies with only asset paths rebased; source edits belong in `compositions/`. All rendered models and selection states were inspected. Their existing 800 × 508 layout and silent looping lengths remain unchanged. The Quick Look overlay intentionally covers file names in the Finder window behind it.

README exports have a 5 MiB budget for the main WebP and 1 MiB for each Finder WebP. Finder animations use lossless WebP to preserve flat UI surfaces. The main animation uses lossy WebP. Exports are decoded to verify all frames and the 15 / 4 / 3 / 3 second durations.

Final README animation total: 3,259,090 bytes. All animation frames decoded successfully and durations match.
