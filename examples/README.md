# Examples

Programs for `bloodbend execute`, one idea each. Copy one and change it. They work in a compositor called `work`:

```sh
bloodbend compositor start headless --name work --type wland --size 1000x700
bloodbend execute --file examples/controls.js
bloodbend compositor stop --name work
```

| Program | Shows |
|---|---|
| [controls.js](controls.js) | reading a window, finding a control in the list, filling fields and clicking a button |
| [waiting.js](waiting.js) | waiting for a text to appear and to disappear, in the window or in one field, and going on when it doesn't come |
| [compositors.js](compositors.js) | starting your own compositor, which stops when the program ends, also when it fails or is killed |
| [holding.js](holding.js) | holding a key during several clicks |
| [drawing.js](drawing.js) | dragging the mouse through many points |
| [programs.js](programs.js) | running other programs: arguments, input, exit codes, a shell, a time limit |
| [pictures.js](pictures.js) | clicking something that `window read` can't see, by finding it in a screenshot |

A `wland` has no GPU. If an app stays blank there, turn off its use of the GPU, such as with `--disable-gpu` for Chromium and
Electron apps.

`holding.js`, `drawing.js` and `pictures.js` use the window that has the focus in `work`, so launch an app there first.

`pictures.js` needs a program called `find-button` in your directory. Write it with any model you like. It gets the path of the
picture and what to look for, and prints the position: `{"x": 400, "y": 220}`.
