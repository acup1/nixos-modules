# Cachix

В `nixos-installer` выберите компонент **Cachix** и включите нужных провайдеров на странице модулей. Все переключатели по умолчанию выключены. Включение добавляет URL в `substituters` и `trusted-substituters`, а ключ провайдера в `trusted-public-keys`.

В ручном селекторе добавьте компонент в список `modules`.

```nix
((import (modulesRoot + "/cachix")).withConfig {
  nixos.components.cachix.providers.nix-community = true;
  darwin.components.cachix.providers.nix-community = true;
})
```

Доступны `nix-community`, `devenv`, `hyprland` и `cuda-maintainers`. Кеши из других модулей продолжают задаваться через `nix.settings`.
