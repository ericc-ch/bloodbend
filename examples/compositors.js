const compositor = "mine";
await tools.compositor.start.headless({ name: compositor, type: "wland", size: { w: 800, h: 600 }, stopWithProgram: true });
const { window } = await tools.launch({ compositor, command: ["zenity", "--info", "--text=Nobody sees this"] });
await tools.window.waitForText({ window, text: "Nobody sees this" });
return (await tools.window.list()).filter((one) => one.id.startsWith(`${compositor}:`));
