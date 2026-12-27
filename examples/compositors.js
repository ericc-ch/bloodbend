const compositor = "mine";
await tools.compositor.start({ name: compositor, type: "wland", size: { w: 800, h: 600 }, stop_with_program: true });
const { window } = await tools.launch({ compositor, command: ["zenity", "--info", "--text=Nobody sees this"] });
await tools.window.wait_for_text({ window, text: "Nobody sees this" });
return (await tools.window.list()).filter((one) => one.id.startsWith(`${compositor}:`));
