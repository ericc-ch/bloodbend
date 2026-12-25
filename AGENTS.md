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

## Comments

Write none, in any language. Use names that explain themselves. The one exception is a workaround that
goes away once someone else fixes their code, on one line with a GitHub link:

```
// WORKAROUND: why, and until when. https://github.com/...
```

`lint-comments` refuses everything else.

## Versions

- A new Blood version goes into the `blood-src` tag in `flake.nix`, `nix/blood.nix` and `toolchain` in `workspace.blood`.
- After `package.lock` changes, set `outputHash` in `nix/bloodbend.nix` to `lib.fakeHash` and copy the hash that the next build prints.
