# Pablo.dots

Mi configuración de Linux para terminal, shells, editores y agentes de IA.

Incluye configuración para Fish, Neovim/LazyVim, tmux, Ghostty, Starship,
agentes y OpenCode. Los archivos se enlazan con GNU Stow y el instalador
detecta la distro automáticamente.

## Instalación

### Automática

```bash
curl -fsSLO https://raw.githubusercontent.com/phar-dev/phardev.dot/refs/heads/master/install.sh
chmod +x install.sh
./install.sh
```

Opciones útiles:

```bash
./install.sh --debian            # Forzar Debian/Ubuntu
./install.sh --arch              # Forzar Arch Linux
./install.sh --branch <rama>     # Instalar desde otra rama
./install.sh --help
```

El instalador instala dependencias base, Fish, Neovim, herramientas auxiliares,
clona este repositorio, configura los dotfiles con Stow y instala los plugins
de tmux con TPM.

### Manual (ya tenés el repo clonado)

```bash
git clone https://github.com/phar-dev/phardev.dot.git
cd phardev.dot
./stow-sync.sh --dry-run   # Ver enlaces que se crearían
./stow-sync.sh             # Crear enlaces en $HOME
```

## Variables y secretos

No se versionan credenciales. OpenCode lee `ENGRAM_CLOUD_TOKEN` y las
credenciales del servidor desde el entorno; tomá como referencia
`opencode/.config/opencode/.env.example`.

En Fish, `~/.env` se carga al iniciar la shell:

```fish
set -gx ENGRAM_CLOUD_TOKEN tu_token_aqui
```

## Herramientas opcionales

Las configuraciones incluyen integraciones para OpenCode, `engram`, `uvx`,
Ghostty y fuentes Nerd Font. Instalá esas herramientas aparte si tu equipo
no las tiene; el repositorio no versiona binarios ni credenciales.
