const { window } = await tools.launch({
  compositor: "work",
  command: ["zenity", "--forms", "--text=Order", "--add-entry=Name", "--add-entry=City"],
});
await tools.window.wait_for_text({ window, text: "City" });

const controls = await tools.window.read({ window, only_controls: true });
const refOf = (control) => controls.split("\n").find((line) => line.includes(control)).match(/ref=(e[\d-]+)/)[1];

await tools.control.fill({ ref: refOf('text box "Name"'), text: "Zoe" });
await tools.control.fill({ ref: refOf('text box "City"'), text: "Oslo" });
const filled = await tools.window.read({ window, containing: "text box" });

await tools.control.click({ ref: refOf('button "OK"') });
return filled;
