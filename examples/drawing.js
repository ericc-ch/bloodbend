const window = (await tools.window.list()).find((one) => one.focused && one.id.startsWith("work:")).id;
const wave = Array.from({ length: 60 }, (_, i) => ({ x: 200 + i * 8, y: Math.round(350 + 100 * Math.sin(i / 8)) }));
const frameMs = 16;

await tools.mouse.down({ window, ...wave[0], release_after_ms: 20000, instant: true });
for (const point of wave.slice(1)) {
  await tools.sleep({ ms: frameMs });
  await tools.mouse.move({ window, ...point, instant: true });
}
await tools.mouse.up({ window });
