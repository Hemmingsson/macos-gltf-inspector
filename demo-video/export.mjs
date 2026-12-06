import { execFileSync } from "node:child_process";
import { mkdir, mkdtemp, readdir, rename, rm, stat } from "node:fs/promises";
import { existsSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const root = fileURLToPath(new URL(".", import.meta.url));
process.chdir(root);
const skillCli = join(root, "../.agents/skills/hyperframes/scripts/plugin-cli.mjs");
const localCli = join(root, "node_modules/.bin/hyperframes");
const runHyperframes = (args) => {
  if (existsSync(skillCli))
    execFileSync("node", [skillCli, "--cli-version", "0.10.10", ...args], { stdio: "inherit" });
  else execFileSync(localCli, args, { stdio: "inherit" });
};
// README demo: Full HD, 24 fps video and lossless 24 fps WebP.
// Finder previews keep their compact rates and dimensions.
const compositions = [
  ["index.html", "demo", 15, 24],
  ["compositions/thumbnails.html", "finder-thumbnails", 4, 24],
  ["compositions/quick-look.html", "quick-look", 3, 24],
  ["compositions/preview-pane.html", "preview-pane", 3, 24],
];
const requested = process.argv.slice(2);
for (const name of requested) {
  if (!compositions.some(([, output]) => output === name))
    throw Error("Unknown composition: " + name);
}
const scratch = await mkdtemp(join(tmpdir(), "gltf-hyperframes-"));
try {
  for (const [composition, name, seconds, fps] of compositions) {
    if (requested.length && !requested.includes(name)) continue;
    const movie = join(scratch, name + ".mp4");
    const webpFps = name === "demo" ? 24 : 12;
    const framesDir = join(scratch, name + "-frames");
    if (name === "demo") {
      // Capture the current composition directly so both deliverables use
      // clean browser frames at native resolution.
      runHyperframes([
        "render", ".", "-c", composition,
        "--format", "png-sequence",
        "--video-frame-format", "png",
        "--fps", String(fps),
        "--resolution", "landscape",
        "-o", framesDir,
      ]);
      const frameFiles = (await readdir(framesDir))
        .filter((file) => file.endsWith(".png"))
        .sort();
      if (frameFiles.length !== fps * seconds)
        throw Error(`Incomplete render of ${composition}: ${frameFiles.length} frames`);
      const firstFrameNumber = frameFiles[0].match(/(\d+)\.png$/)?.[1];
      const sequencePattern = frameFiles[0].replace(/\d+\.png$/, "%06d.png");
      if (!firstFrameNumber || sequencePattern === frameFiles[0])
        throw Error(`Unexpected frame filename: ${frameFiles[0]}`);
      execFileSync("ffmpeg", [
        "-y", "-loglevel", "error",
        "-framerate", String(fps),
        "-start_number", String(Number(firstFrameNumber)),
        "-i", join(framesDir, sequencePattern),
        "-frames:v", String(frameFiles.length),
        "-c:v", "libx264", "-crf", "15", "-preset", "slow",
        "-pix_fmt", "yuv420p", "-movflags", "+faststart",
        movie,
      ], { stdio: "inherit" });
      await rename(movie, join(root, "../docs/demo.mp4"));
    } else {
      runHyperframes([
        "render", ".", "-c", composition,
        "--quality", "looks", "--fps", String(fps), "-o", movie,
      ]);
      await mkdir(framesDir, { recursive: true });
      execFileSync(
        "ffmpeg",
        ["-y", "-loglevel", "error", "-i", movie, "-vf", `fps=${webpFps},scale=800:-2`, join(framesDir, "f%04d.png")],
        { stdio: "inherit" },
      );
    }
    const frames = (await readdir(framesDir))
      .filter((file) => file.endsWith(".png"))
      .sort();
    if (frames.length !== webpFps * seconds)
      throw Error(`Incomplete render of ${composition}: ${frames.length} frames`);
    const encoded = join(scratch, name + ".webp");
    const inputs = frames.flatMap((file, i) => [
      "-d",
      String(Math.round(((i + 1) * 1000) / webpFps) - Math.round((i * 1000) / webpFps)),
      ...(name === "demo" ? ["-lossless", "-exact"] : []),
      join(framesDir, file),
    ]);
    execFileSync(
      "img2webp",
      [
        "-loop",
        "0",
        ...(name === "demo" ? ["-m", "6"] : ["-lossless", "-m", "6"]),
        ...inputs,
        "-o",
        encoded,
      ],
      { stdio: "inherit" },
    );
    if (name === "demo") {
      // Check decoded canvas pixels against the exact PNGs used for encoding.
      // Frames from separate browser renders can differ slightly, so compare
      // against this render while its clean sources are still available.
      for (const index of [0, 119, 239, 359]) {
        const source = execFileSync("ffmpeg", [
          "-v", "error", "-i", join(framesDir, frames[index]),
          "-f", "rawvideo", "-pix_fmt", "rgba", "pipe:1",
        ], { maxBuffer: 16 * 1024 * 1024 });
        const decoded = execFileSync("ffmpeg", [
          "-v", "error", "-ignore_loop", "1", "-i", encoded,
          "-vf", `select=eq(n\\,${index})`,
          "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgba", "pipe:1",
        ], { maxBuffer: 16 * 1024 * 1024 });
        if (!source.equals(decoded))
          throw Error(`Lossless WebP pixel mismatch at frame ${index + 1}`);
      }
    }
    const sizeLimit = 1 * 1024 * 1024;
    if (name !== "demo" && (await stat(encoded)).size > sizeLimit)
      throw Error(`${name}.webp exceeds its README size budget (${sizeLimit} bytes)`);
    await rename(encoded, join(root, "../docs", name + ".webp"));
  }
} finally {
  await rm(scratch, { recursive: true, force: true });
}
