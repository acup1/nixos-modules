{pkgs, name, title, command}:
pkgs.writeTextFile {
  name = "${name}-session";
  destination = "/share/wayland-sessions/${name}.desktop";
  passthru.providedSessions = [name];
  text = ''
    [Desktop Entry]
    Name=${title}
    Type=Application
    Exec=${command}
    DesktopNames=miniWM
  '';
}
