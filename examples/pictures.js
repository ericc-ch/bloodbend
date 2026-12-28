const compositor = "work";
const window = (await tools.window.list({ compositor })).windows.find((one) => one.focused).id;

const picture = await tools.screen.screenshot({ compositor });
const found = await tools.run({ command: ["./find-button", picture.path, "Import"], timeoutMs: 30000 });
if (found.exitCode !== 0) throw new Error(found.stderr);

const { x, y } = JSON.parse(found.stdout);
return (await tools.mouse.click({ window, x, y })).text;
