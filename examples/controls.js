const { window } = await tools.launch({
  compositor: "work",
  command: ["zenity", "--forms", "--text=Order", "--add-entry=Name", "--add-entry=City"],
});
await tools.window.waitForText({ window, text: "City" });

const name = await tools.control.find({ window, role: "text box", name: "Name" });
const city = await tools.control.find({ window, role: "text box", name: "City" });
await tools.control.fill({ ref: name.ref, text: "Zoe" });
await tools.control.fill({ ref: city.ref, text: "Oslo" });
const filled = await tools.window.read({ window, containing: "text box" });

const ok = await tools.control.find({ window, role: "button", name: "OK" });
await tools.control.click({ ref: ok.ref });
return filled.controls;
