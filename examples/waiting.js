const { window } = await tools.launch({
  compositor: "work",
  command: ["sh", "-c", "(sleep 1; echo '# Saved'; sleep 60) | zenity --progress --text=Saving"],
});
await tools.window.wait_for_text({ window, text: "Saving" });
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
return outcome;
