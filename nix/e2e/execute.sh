js() { b execute --code "$@"; }
has "a program's log" '[1,"a"]' js 'console.log([1, "a"])'
no "a value without a JSON form" "a value of type BigInt, which has no JSON form; return String(n) instead" js 'return { n: [10n] }'
has "a date as JSON has it" '{"at":"1970-01-01T00:00:00.000Z"}' js 'return { at: new Date(0) }'
no "an unknown field in a region" "there is no field width" js 'await tools.screen.screenshot({ compositor: "niri", region: { x: 0, y: 0, w: 5, h: 5, width: 9 } })'
no "a field that is not a boolean" "only_controls: expected" js "await tools.window.read({ window: '$calc', only_controls: 'yes' })"
has "text comes back as it is" "a \"b\"" js 'return "a \"b\""'
has "a program's picture" '[90,30]' js 'const s = await tools.screen.screenshot({ compositor: "niri", region: { x: 1, y: 2, w: 90, h: 30 } }); return [s.w, s.h]'
has "a program clicks by ref" "pressed" js "const text = await tools.window.read({ window: '$calc', containing: '\"9\"', only_controls: true });
  return (await tools.control.click({ ref: text.match(/ref=(e[\d-]+)/)[1] })).text"
has "a program uses the mouse" "clicked 1000,600" js "await tools.window.focus({ window: '$viewer' });
  return (await tools.mouse.click({ window: '$viewer', x: 1000, y: 600, button: 'middle' })).text"
sleep 0.3
count "middle clicks" 'button: 274 .*pressed' 1
has "a program can catch a failed tool" "caught: there is no window niri:999" js 'try { await tools.window.focus({ window: "niri:999" }) } catch (e) { return "caught: " + e.message }'
has "a failed tool rejects its promise" "caught: there is no window niri:999" js 'return await tools.window.focus({ window: "niri:999" }).catch((e) => "caught: " + e.message)'
has "unknown tools and bad input reject too" "rejected,rejected,rejected" js 'return (await Promise.allSettled([tools.mouse.clik({}), tools.window.focus(1), tools.window.focus({ window: "niri:999" })])).map((r) => r.status).join()'
no "a failed tool ends the program" "no window niri:999" js 'await tools.window.focus({ window: "niri:999" })'
no "a tool that doesn't exist" "there is no tools.mouse.clik" js 'await tools.mouse.clik({})'
no "input a tool can't use" "tools.window.focus({ window: string })" js 'await tools.window.focus({ windw: 1 })'
no "a program that isn't JavaScript" "SyntaxError" js 'return ('
no "a program that never ends" "exceeded the configured timeoutMs" js 'while (true) {}' --timeout-ms 300
no "a failed program as JSON" '"logs":["hi"]' js 'console.log("hi"); throw new Error("boom")' --json
has "a program sleeps" "true" js 'const from = Date.now(); await tools.sleep({ ms: 300 }); return Date.now() - from >= 300'
no "a sleep without a length" "tools.sleep({ ms: number })" js 'await tools.sleep({})'
no "a sleep that is too long" "sleep at most 60000" js 'await tools.sleep({ ms: 60001 })'

