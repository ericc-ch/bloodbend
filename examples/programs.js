const sorted = await tools.run({ command: ["sort", "--reverse"], stdin: "a\nc\nb\n" });

const missing = await tools.run({ command: ["cat", "/no/such/file"] });
if (missing.exit_code !== 0) console.log(missing.stderr.trim());

const piped = await tools.run({ command: ["sh", "-c", "seq 100 | tail -n 1"] });

let slow = "finished";
try {
  await tools.run({ command: ["sleep", "30"], timeout_ms: 200 });
} catch (error) {
  slow = error.message;
}

return { sorted: sorted.stdout.split("\n"), missing: missing.exit_code, piped: piped.stdout.trim(), slow };
