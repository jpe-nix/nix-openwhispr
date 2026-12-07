# Migrating to the canonical repository

Use `github:jpe-nix/nix-openwhispr?ref=v1` as the flake input. This release
renames the Home Manager options, adds Linux support, and adds NixOS and
nix-darwin modules. Every earlier option name still evaluates and prints a
warning, so the release stays on the `v1` major line.

## Who this is for

Users of the earlier `v1` flake input in a Home Manager configuration. Users
of upstream OpenWhispr's `nix/module.nix` on NixOS are covered in the last
section.

## Behavior changes to review

Earlier option paths remain evaluable and print a warning naming their
replacement. Review these behavior changes when migrating:

- The defaults are unchanged from v1: `modelBootstrap = false` maps to
  `models.bootstrap = false`, and `autoStart = false` maps to
  `autostart.enable = false`. No setting is needed to preserve these defaults.
- In v1, `settings` wrote renderer localStorage values. The canonical
  `settings` option supplies environment variables for uppercase environment
  variable names. For compatibility, keys that are not uppercase environment
  variable names are still written to localStorage and produce a deprecation
  warning, but are not exported as environment variables. Move those keys to
  `rendererSettings`.
- The earlier `transcription.url` and `transcription.model` paths now map to
  `transcription.endpoint.url` and `transcription.endpoint.model`. Both old
  paths evaluate with rename warnings.
- A configured `launchdLabel` is honored. Its default remains
  `com.dryvist.nix-openwhispr`, unchanged from v1.

- Use the canonical input URL `github:jpe-nix/nix-openwhispr?ref=v1`.
- `programs.openwhispr.models` is a submodule. A package assigned to `models`
  still works: it becomes `models.package`, with a warning.
- The launch agent label default remains `com.dryvist.nix-openwhispr`, as in
  v1. When a different custom label is configured, activation unloads the
  earlier v1 agent plist if present; it does not delete the old plist.
- When `apiKeyFiles` names a key file, the launch agent starts the
  `openwhispr-start` wrapper, which execs the application binary. Without key
  files it starts the binary directly, as before.
- The module does not link or write the application's `.env` file in its data
  directory. Keys already there stay where they are. See
  [the environment section](options.md#environment-and-precedence).

## Other changes

- `x86_64-linux` is supported: the application package wraps the Linux AppImage.
- On Linux, `autostart.enable` starts a systemd user service.
- The `nixosModules.default` and `darwinModules.default` outputs are new.

## Option mapping

- `enable`: unchanged.
- `package`: unchanged. Defaults to this flake's package for the host system.
- `models`: now `models.package`, inside a submodule that also has
  `models.bootstrap`. A package still works; warns.
- `modelBootstrap`: now `models.bootstrap`. Renamed; warns.
- `autoStart`: now `autostart.enable`. Renamed; warns.
- `settings.<non-uppercase-key>`: still writes that value to renderer
  localStorage for compatibility; warns and is not exported as an environment
  variable. Move it to
  `rendererSettings.<key>`.
- `localTranscriptionProvider`: now `transcription.provider`. Renamed; warns.
- `whisperModel`: now `transcription.whisperModel`. Renamed; warns.
- `parakeetModel`: now `transcription.parakeetModel`. Renamed; warns.
- `transcription.url` and `transcription.model`: now
  `transcription.endpoint.url` and `transcription.endpoint.model`. Renamed;
  warn.
- `launchdLabel`: still accepts a custom label. Its default is
  `com.dryvist.nix-openwhispr`, unchanged from v1.

## Before and after

Before, using the earlier `v1` option names. This is the configuration that
the `hm-v1-compat` check evaluates:

```nix
programs.openwhispr = {
  enable = true;
  autoStart = false;
  modelBootstrap = true;
  localTranscriptionProvider = "whisper";
  whisperModel = "base";
};
```

After, with `github:jpe-nix/nix-openwhispr?ref=v1`:

```nix
programs.openwhispr = {
  enable = true;
  autostart.enable = false;
  models.bootstrap = true;
  transcription = {
    provider = "whisper";
    whisperModel = "base";
  };
};
```

## Steps

1. Change the input URL to `github:jpe-nix/nix-openwhispr?ref=v1`.
2. Run `nix flake update nix-openwhispr`.
3. Rebuild with your usual Home Manager or nix-darwin command.
4. Read the rename warnings; each one names the new option.
5. Rename each option using the mapping above. The v1 defaults remain unchanged.

## Upstream NixOS module users

If you import upstream OpenWhispr's `nix/module.nix`,
`programs.openwhispr.users` keeps its meaning: the listed users join the ydotool
and uinput groups. To use this flake's module instead, import
`nix-openwhispr.nixosModules.default`. Its `waylandPaste.enable` option, default
`true`, turns on ydotool and uinput, as upstream's module does.
