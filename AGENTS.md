# bloodbend

## Checks

While you iterate, run only the fast checks, in `nix develop`:

```sh
blood check
blood lint --dead app pkg/*
lint-comments
```

Once you're sure there's no more rapid iteration, run e2e:

```sh
nix run .#e2e
```

## Timing

Never add a delay, or tune one, to make something work. Wait for a real signal from the app or the
compositor, or act the way a person does, which is the default for the mouse and the keyboard. If there
is no signal, say in the result what isn't known.

## Explicit

No magic, in the commands and in the code, even if that is longer. A function takes what it depends on as an
argument or names it in `needs`. A state, a reason or a choice has its own type, not a string. What runs after
something else is written after it.

## Comments

Write none, in any language. Use names that explain themselves. The one exception is a workaround that
goes away once someone else fixes their code, on one line with a GitHub link:

```
// WORKAROUND: why, and until when. https://github.com/...
```

`lint-comments` refuses everything else.

## Versions

- bloodbend stays at 0.0.x: raise only the last number, until the owner says to raise the minor one. The owner is its only user, so nothing has to stay compatible.
- A new Blood version goes into the `blood-src` tag in `flake.nix`, `nix/blood.nix` and `toolchain` in `workspace.blood`.
- After `package.lock` changes, set `outputHash` in `nix/bloodbend.nix` to `lib.fakeHash` and copy the hash that the next build prints.
