{
  stdenv,
  callPackage,
  version ? "latest",
}:
if stdenv.hostPlatform.isDarwin then
  callPackage ./darwin.nix { inherit version; }
else
  callPackage ./linux.nix { inherit version; }
