{ pkgs ? import <nixpkgs> {} }:

let
  system = pkgs.stdenv.hostPlatform.system;
  mkLinux = pkgs.callPackage ./linux-package.nix {};
  mkDarwin = pkgs.callPackage ./darwin-package.nix {};

  mkApp = repo: {
    pname ? repo,
    version,
    bundleName,
    description,
    linuxX86,
    linuxArm,
    darwin,
    darwinCli ? null,
  }: let
    releaseUrl = "https://github.com/storytold/${repo}/releases/download/v${version}";
    common = { inherit pname version releaseUrl description; };
    macos = mkDarwin (common // {
      inherit bundleName;
      hash = darwin;
      cliHash = darwinCli;
    });
  in {
    x86_64-linux = mkLinux (common // { hash = linuxX86; });
    aarch64-linux = mkLinux (common // { hash = linuxArm; });
    aarch64-darwin = macos;
    x86_64-darwin = macos;
  }.${system} or null;
in {
  craft-launcher = mkApp "craft-launcher" {
    pname = "artcraft-launcher";
    version = "0.21.0";
    bundleName = "ArtCraft Launcher";
    description = "Official launcher and updater for ArtCraft applications";
    linuxX86 = "sha256-2c72yTt3uvsC/zJqsi0l+1Fb8wiYPr8rs7PAOkGJ53Q=";
    linuxArm = "sha256-K0d3yHu0H2x4ePoHg/cSw4+mVZvXqwvWInjAxchoDGw=";
    darwin = "sha256-q6tYH7iTP48KuIJHXxDxh6JE+spOKDSBeiaCrVDD4xM=";
  };

  photocraft = mkApp "photocraft" {
    version = "0.24.6";
    bundleName = "PhotoCraft";
    description = "Photo editor and layered document tool written from scratch in Rust";
    linuxX86 = "sha256-tP4llN8UgaPCQ0js+qsmEehZT3Vzc7cJdfWAJjWieFk=";
    linuxArm = "sha256-MpCZze4gqLt5ONgOgM8dGcC3C+G6NZ1lOq61mLrUTn8=";
    darwin = "sha256-JzdKNISTMABZJzysS49i3cLXMrlGuQvsQoIOtvgPIRc=";
    darwinCli = "sha256-VVDv7q5siZh0beZ4FqWtXTUKCsnbIEVvbadzgQ+/Uwo=";
  };

  vectorcraft = mkApp "vectorcraft" {
    version = "0.25.3";
    bundleName = "VectorCraft";
    description = "Vector illustration and graphics editor written in pure Rust";
    linuxX86 = "sha256-58MxsmYnN5KEMUS7vaWJrZXNvLecIQ/zPV4Q/zU5lfE=";
    linuxArm = "sha256-Gmhw5AxG2LoIqp+zqb9boOeugm3EMmm4pyoBP6MpKyI=";
    darwin = "sha256-FAAkzi8hrUZyB/TYeqfoFQJM/B5Jw+SrJtGalCE1xvE=";
    darwinCli = "sha256-ta3liRsksnrtik+FTYoG/pXCTCAx0zSm5Xn4K9D8NjE=";
  };

  filmcraft = mkApp "filmcraft" {
    version = "0.21.1";
    bundleName = "FilmCraft";
    description = "Nonlinear video editor written from scratch in pure Rust";
    linuxX86 = "sha256-iZ6ILgsJ7Lt/OQOzurxh53T7nFFwdOPwxHr7G5G5oXI=";
    linuxArm = "sha256-HUkEE2Jg3FZtxzNafX8sEBulL0Vayh5D9FwmUdwpZDI=";
    darwin = "sha256-mGOISvLkyz7zV9Xd03P2LGJNYvj+yfMdCaE2skPVM8M=";
    darwinCli = "sha256-l1gMFqnsX0XKJ0j9XVnWiTF/lHpHdrF6fiNkAduHe3U=";
  };

  lightcraft = mkApp "lightcraft" {
    version = "0.23.0";
    bundleName = "LightCraft";
    description = "Non-destructive photo and RAW development editor in pure Rust";
    linuxX86 = "sha256-Io4UjZj478Of92K1Jm1ErqZaMCd4AY+HG2F8XOAX8Ws=";
    linuxArm = "sha256-FqXwA/MgePHWJql5aJ3fA0bAnqL07jdyKNrFfR9vZdU=";
    darwin = "sha256-ArPZG0zcQJz0I6BEOQbyde4mmT7icFJU8wPdKgAbXcE=";
    darwinCli = "sha256-v7xwiRMUofZIbSPB4vAmTTtrKUzQUxBBvkCX+tx2sLo=";
  };

  pdfcraft = mkApp "pdfcraft" {
    version = "0.23.2";
    bundleName = "PdfCraft";
    description = "PDF reader and editor written from scratch in pure Rust";
    linuxX86 = "sha256-gihdRb2cpFCsRTEyjUW7JfGmBjzpqO8+gMp2V46khX4=";
    linuxArm = "sha256-d6feDgc4kbYLR/EUrKKSdi/NmOeLTNtOsG+nQihO9fM=";
    darwin = "sha256-Jq7/9az1VkEbpxVYak4pkpBGam5FyZUMmLKAa5d6xWQ=";
    darwinCli = "sha256-8HGDC/4dtlEXhylhMau6CKa6RQoYcdosEP57Y3cUG/Q=";
  };

  effectcraft = mkApp "effectcraft" {
    version = "0.26.0";
    bundleName = "EffectCraft";
    description = "Motion graphics and visual compositing tool in pure Rust";
    linuxX86 = "sha256-0XYDXv1auwqLVeOHUEqpz3HQC0+9Vi0g9o+t9v7HN1c=";
    linuxArm = "sha256-SpHPKKs5MXPl/uZdt9g7NcoL96wvqdEpQhdgPRKXP84=";
    darwin = "sha256-DlIvUkFovgVtV1whb4/wyU7PkX87H4BuNSyCr2AgkXk=";
    darwinCli = "sha256-B7q1aCSto4Ac7+45a+uQGydRlvy+nagNyWd0TcFwOpA=";
  };

  designcraft = mkApp "designcraft" {
    version = "0.22.0";
    bundleName = "DesignCraft";
    description = "Page and publication layout design editor in pure Rust";
    linuxX86 = "sha256-zvOVbLvU3xCHvIRSAOWeXEeGZqQLGCnUuWWS4Af9m6Y=";
    linuxArm = "sha256-pWDUGX4VPbzMwu1prESNt/VKL2Faox7wrkpbLOmwOgQ=";
    darwin = "sha256-Rq2cmCbsWRXUaC0ita3W2rluNLSxrne9rsIoRBLdNEM=";
    darwinCli = "sha256-+WAVG/q6yHtqpBOn6+knIhJ9s8nOLQKytjU2J+8OVoA=";
  };

  wordcraft = mkApp "wordcraft" {
    version = "0.21.0";
    bundleName = "WordCraft";
    description = "Word processor reimplementation written in pure Rust";
    linuxX86 = "sha256-wlKKkqGO7Te9GUOTI8+G+2fQUIi1ye+SWlEFwum13ec=";
    linuxArm = "sha256-zMX+ewtwXBPderE28WpiaJ9Yp6u9hfP5jalzVIizsL4=";
    darwin = "sha256-4IY5uqHkXu0zQeSpG6s352tc+8JZ3YVr8ogaAmSCPPo=";
    darwinCli = "sha256-EK/73HmLoXvV0TZCKslNRg/gBvpzhBLy0PzHazh9z9A=";
  };

  soundcraft = mkApp "soundcraft" {
    version = "0.21.0";
    bundleName = "SoundCraft";
    description = "Digital audio workstation (DAW) in pure Rust";
    linuxX86 = "sha256-hlwAQwX4cE/FVouUoo229s5cKAmgo840oC9iwH/az5g=";
    linuxArm = "sha256-gpWczIEt63joQdNiBH8YzWcxilSzmEx662ZQjlK2qeU=";
    darwin = "sha256-aGmfZBynT/BSFyV7EWREpnLUqdRHWXiOtx1oVUu851I=";
    darwinCli = "sha256-j3Za6SkXJUtSMddeiaz5A/cljyPRYEMFOF++k+/Ntqc=";
  };

  deckcraft = mkApp "deckcraft" {
    version = "0.20.0";
    bundleName = "DeckCraft";
    description = "Presentations and slide deck editor in pure Rust";
    linuxX86 = "sha256-O6J2y5lLWYqiDfw9MqqjmgJd7qxZrquixVwSCwfZIMg=";
    linuxArm = "sha256-8KZslkkEhNmc3NHCB57jeFUeRRcfEuHlS+s7g4e4/qQ=";
    darwin = "sha256-6CDujw1M+TjeHnWWB6ReY2ERHJOOyhSRx5bVgl1urYY=";
    darwinCli = "sha256-v0u/XkTMb3ZMbvi2warRR55+oQhxF3sK7nUq7uxWfcA=";
  };

  cadcraft = mkApp "cadcraft" {
    version = "0.21.0";
    bundleName = "CADCraft";
    description = "Computer-aided design and drafting CAD app in pure Rust";
    linuxX86 = "sha256-tjan5+WkF/PzQlFnATuEipgpuWHyE3JgNlSlUjUk3/Q=";
    linuxArm = "sha256-ML70FXUAQEg4OqoMQQCarcJBPcNK6BbSiCYtX7OlFfc=";
    darwin = "sha256-5bZDITk65NLdOiTDIOV7fY1Jd8Cxt+xifuEaQwgBnBw=";
    darwinCli = "sha256-GEGdlsw4TATBk5w14+c/0ZWPGVRAo21nAERpEi/0sgI=";
  };

  gridcraft = mkApp "gridcraft" {
    version = "0.20.0";
    bundleName = "GridCraft";
    description = "Spreadsheet editor in pure Rust";
    linuxX86 = "sha256-yZC7gRaNUDgqxRlLCcuT20zTeiHM1RfBkPVVf1cjMWU=";
    linuxArm = "sha256-NK/ajRFSIYXRPFTiyp1tfSjVS+XB4YlKuQ/ZKMNrz1M=";
    darwin = "sha256-IZu3fKjc0aMtBdskHD/+9dz6JjdAxT291EojXkxZoJg=";
    darwinCli = "sha256-vDW9x2fuTgWGiNTJa3CUYWO/su1a6gCa9tlSHSsU+c0=";
  };
}
