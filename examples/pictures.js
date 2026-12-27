const compositor = "work";
const window = (await tools.window.list()).find((one) => one.focused && one.id.startsWith(`${compositor}:`)).id;

const picture = await tools.screen.screenshot({ compositor });
const found = await tools.run({ command: ["./find-button", picture.path, "Import"], timeout_ms: 30000 });
if (found.exit_code !== 0) throw new Error(found.stderr);

const { x, y } = JSON.parse(found.stdout);
return (await tools.mouse.click({ window, x, y })).text;
