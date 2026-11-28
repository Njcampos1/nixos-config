# modules/apps/dotnet.nix
#
# Entorno de desarrollo C# / .NET (se edita con VS Code / Zed).
#
# Decisión de diseño: el SDK va a nivel de SISTEMA, no solo en un devShell.
# Motivo: los editores lanzados desde el menú de aplicaciones no heredan el
# entorno de `nix develop` ni de direnv, así que sus extensiones de C# no
# encontrarían un SDK que solo exista dentro del flake del proyecto.
#
# Rider se eliminó: en nixpkgs arrastra dotnet-sdk 10, que no está en la caché
# binaria y se compilaba desde fuente (agotaba la RAM).
#
# Los flakes por proyecto siguen siendo útiles: fijan la versión exacta del SDK
# para el trabajo en terminal y para que el proyecto sea reproducible en otra máquina.

{ pkgs, ... }:

let
  # SDK combinado. Tener 8 y 9 a la vez evita tener que reconstruir el sistema
  # cuando un proyecto del curso pida <TargetFramework>net8.0</TargetFramework>
  # y otro pida net9.0.
  #
  # ¿Necesitas .NET 10? Verifica primero que exista en tu canal:
  #     nix search nixpkgs dotnetCorePackages.sdk_10_0
  # y si está, agrégalo a esta lista.
  dotnet = with pkgs.dotnetCorePackages;
    combinePackages [
      sdk_8_0
      sdk_9_0
    ];
in
{
  environment.systemPackages = with pkgs; [
    dotnet

    # Depurador de .NET para VS Code / Zed.
    netcoredbg

    # Utilidades que aparecen constantemente en cursos de C#:
    # - powershell: algunos materiales de Microsoft dan los comandos en pwsh
    # - mono: solo si el curso toca .NET Framework antiguo o Unity
    # powershell
    # mono
  ];

  environment.variables = {
    # Las extensiones de C# y el CLI buscan el SDK aquí. Sin esto pueden
    # decir "No .NET SDK found" aunque `dotnet --version` funcione.
    DOTNET_ROOT = "${dotnet}/share/dotnet";

    # Sin telemetría y sin el mensaje de bienvenida en cada comando.
    DOTNET_CLI_TELEMETRY_OPTOUT = "1";
    DOTNET_NOLOGO = "1";
  };

  # Los editores y `dotnet watch` vigilan el árbol de archivos completo del
  # proyecto; con el límite por defecto de inotify la indexación se degrada.
  boot.kernel.sysctl = {
    "fs.inotify.max_user_watches" = 524288;
    "fs.inotify.max_user_instances" = 512;
  };

  # configuration.nix ya activa programs.nix-ld con icu, openssl, zlib y curl,
  # que es lo que necesitan los binarios precompilados que descargan las
  # extensiones de C# (OmniSharp / C# Dev Kit). No hace falta tocar nada ahí.
}
