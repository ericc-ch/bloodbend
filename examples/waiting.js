const finished = (await tools.run({ command: ["mktemp", "--dry-run"] })).stdout.trim();
const save = `until rm ${finished} 2> /dev/null; do sleep 0.1; done; echo '# Saved'; sleep 60`;
const { window } = await tools.launch({ compositor: "work", command: ["sh", "-c", `(${save}) | zenity --progress --text=Saving`] });
await tools.window.wait_for_text({ window, text: "Saving" });
await tools.run({ command: ["touch", finished] });
await tools.window.wait_for_text_gone({ window, text: "Saving", timeout_ms: 30000 });

const shows = async (text) => {
  try {
    await tools.window.wait_for_text({ window, text, timeout_ms: 500 });
    return true;
  } catch (error) {
    console.log(error.message);
    return false;
  }
};
const outcome = { saved: await shows("Saved"), error: await shows("Error") };

await tools.window.close({ window });

const form = await tools.launch({ compositor: "work", command: ["zenity", "--forms", "--add-entry=From", "--add-entry=To"] });
await tools.window.wait_for_text({ window: form.window, text: "To" });
const { controls } = await tools.window.read({ window: form.window, only_controls: true });
const to = controls.find((one) => one.role === "text box" && one.name === "To");
await tools.control.fill({ ref: to.ref, text: "Oslo" });
await tools.window.wait_for_text({ window: form.window, ref: to.ref, text: "Oslo" });
await tools.window.close({ window: form.window });
return outcome;
