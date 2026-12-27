const window = (await tools.window.list()).find((one) => one.focused && one.id.startsWith("work:")).id;

await tools.keyboard.down({ window, keys: "shift", release_after_ms: 20000 });
for (const x of [200, 300, 400]) {
  await tools.mouse.click({ window, x, y: 300 });
}
await tools.keyboard.up({ window, keys: "shift" });
