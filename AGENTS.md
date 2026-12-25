# bloodbend

## Checks

While you iterate, run only the fast checks, in `nix develop`:

```sh
blood check
blood lint --dead app pkg/*
```

Once you're sure there's no more rapid iteration, run e2e:

```sh
nix run .#e2e
```
