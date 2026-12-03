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
// README exports: 30 fps video, 15/12 fps WebP, capped display resolution.
const compositions = [
  ["index.html", "demo", 15, 30],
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
    runHyperframes([
      "render",
      ".",
      "-c",
      composition,
      "--quality",
      "looks",
      "--fps",
      String(fps),
      "-o",
      movie,
    ]);
    if (name === "demo") {
      execFileSync("ffmpeg", ["-y", "-loglevel", "error", "-i", movie,
        "-vf", "scale=1600:-2", "-c:v", "libx264", "-crf", "23",
        "-preset", "slow", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
        join(root, "../docs/demo.mp4")], {stdio: "inherit"});
    }
    const webpFps = name === "demo" ? 15 : 12;
    const webpWidth = name === "demo" ? 1280 : 800;
    const framesDir = join(scratch, name + "-frames");
    await mkdir(framesDir, { recursive: true });
    execFileSync(
      "ffmpeg",
      [
        "-y",
        "-loglevel",
        "error",
        "-i",
        movie,
        "-vf",
        `fps=${webpFps},scale=${webpWidth}:-2`,
        join(framesDir, "f%04d.png"),
      ],
      { stdio: "inherit" },
    );
    const frames = (await readdir(framesDir))
      .filter((file) => file.endsWith(".png"))
      .sort();
    if (frames.length !== webpFps * seconds)
      throw Error(`Incomplete render of ${composition}: ${frames.length} frames`);
    const encoded = join(scratch, name + ".webp");
    const inputs = frames.flatMap((file, i) => [
      "-d",
      String(Math.round(((i + 1) * 1000) / webpFps) - Math.round((i * 1000) / webpFps)),
      join(framesDir, file),
    ]);
    execFileSync(
      "img2webp",
      [
        "-loop",
        "0",
        ...(name === "demo" ? ["-lossy", "-q", "65", "-m", "6"] : ["-lossless", "-m", "6"]),
        ...inputs,
        "-o",
        encoded,
      ],
      { stdio: "inherit" },
    );
    const sizeLimit = (name === "demo" ? 5 : 1) * 1024 * 1024;
    if ((await stat(encoded)).size > sizeLimit)
      throw Error(`${name}.webp exceeds its README size budget (${sizeLimit} bytes)`);
    await rename(encoded, join(root, "../docs", name + ".webp"));
  }
} finally {
  await rm(scratch, { recursive: true, force: true });
}
