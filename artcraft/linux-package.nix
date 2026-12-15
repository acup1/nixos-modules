{
  lib,
  stdenv,
  stdenvNoCC,
  fetchurl,
  runtimeShell,
  alsa-lib,
  cups,
  dbus,
  fontconfig,
  freetype,
  libGL,
  libglvnd,
  libxkbcommon,
  vulkan-loader,
  wayland,
  libx11,
  libxcursor,
  libxext,
  libxi,
  libxinerama,
  libxrandr,
  libxrender,
  libxcb,
  zenity,
}: {
  pname,
  version,
  releaseUrl,
  hash,
  description,
}: let
  archivePrefix = "${pname}-${version}-linux-${stdenv.hostPlatform.parsed.cpu.name}";
  runtimeLibs = lib.makeLibraryPath [
    alsa-lib
    cups.lib
    dbus
    fontconfig
    freetype
    libGL
    libglvnd
    libxkbcommon
    stdenv.cc.cc.lib
    vulkan-loader
    wayland
    libx11
    libxcursor
    libxext
    libxi
    libxinerama
    libxrandr
    libxrender
    libxcb
  ];

  loader = stdenv.cc.bintools.dynamicLinker;
in stdenvNoCC.mkDerivation {
  inherit pname version;
  src = fetchurl {
    url = "${releaseUrl}/${archivePrefix}.tar.gz";
    inherit hash;
  };

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    tar -xzf "$src" --strip-components=1 -C "$out" \
      "${archivePrefix}/bin" "${archivePrefix}/share"
    test -x "$out/bin/${pname}"
    mv "$out/bin" "$out/libexec"
    mkdir "$out/bin"

    # Keep upstream ELF files intact and resolve libraries only at launch.
    for exe in "$out"/libexec/*; do
      if [ -f "$exe" ] && [ -x "$exe" ]; then
        wrapper="$out/bin/$(basename "$exe")"
        cat > "$wrapper" <<'EOF'
    #!${runtimeShell}
    export PATH="${lib.makeBinPath [ zenity ]}:$PATH"
    export LD_LIBRARY_PATH="${runtimeLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    EOF
        printf 'exe=%q\n' "$exe" >> "$wrapper"
        cat >> "$wrapper" <<'EOF'
    if [ -n "''${NIX_LD:-}" ] && [ -x "$NIX_LD" ]; then
      export NIX_LD="${loader}"
      exec "$exe" "$@"
    fi
    exec "${loader}" --argv0 "$exe" "$exe" "$@"
    EOF
        chmod +x "$wrapper"
      fi
    done
    runHook postInstall
  '';

  meta = with lib; {
    inherit description;
    homepage = "https://getartcraft.com/apps";
    license = with licenses; [ mit asl20 ];
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    mainProgram = pname;
    sourceProvenance = [ sourceTypes.binaryNativeCode ];
  };
}
