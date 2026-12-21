#!/bin/bash

# =====================================================
# 🐧 INSTALADOR PARA DISTROS DEBIAN-BASED
# Debian, Ubuntu, Linux Mint, Pop!_OS, etc.
# =====================================================

# Cargar funciones base
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/install-base.sh"

# Paquetes esenciales para Debian/Ubuntu
# Usamos nombres abstractos; package_name() mapea a concretos
DEBIAN_BASE_PACKAGES=(
  "build-essential"
  "curl" "wget" "git"
  "stow" "tmux"
  "unzip" "zip" "p7zip-full" "tar"
  "ripgrep" "fzf" "jq"
  "bat" "eza" "lsd"
  "htop" "ncdu" "tree"
  "silversearcher-ag"
  "software-properties-common"
  "xclip"
  "pkg-config"
  "libssl-dev"
)

# Mapear nombres abstractos a paquetes de Debian/Ubuntu
package_name() {
  case "$1" in
    bat)        echo "batcat" ;;
    gh)         echo "gh" ;;
    lazygit)    echo "lazygit" ;;
    eza)        echo "eza" ;;  # Disponible en Debian 12+
    lsd)        echo "lsd" ;;  # Disponible en Ubuntu 22.04+
    p7zip-full) echo "p7zip-full" ;;
    pkg-config) echo "pkg-config" ;;
    openssl)    echo "libssl-dev" ;;
    libssh2)    echo "libssh2-dev" ;;
    *)          echo "$1" ;;
  esac
}

# =====================================================
# 📦 DETECCIÓN DE DISTRO
# =====================================================

detect_debian_variant() {
  if [ -f /etc/os-release ]; then
    source /etc/os-release
    case "$ID" in
      debian)
        echo "debian"
        ;;
      ubuntu)
        echo "ubuntu"
        ;;
      linuxmint)
        echo "mint"
        ;;
      pop)
        echo "popos"
        ;;
      elementary)
        echo "elementary"
        ;;
      zorin)
        echo "zorin"
        ;;
      fedora|rhel|centos|rocky|alma)
        # No es debian-based
        echo "not-debian"
        ;;
      *)
        # Podría ser debian
        if [ -f /etc/debian_version ]; then
          echo "debian-unknown"
        else
          echo "unknown"
        fi
        ;;
    esac
  elif [ -f /etc/debian_version ]; then
    echo "debian"
  else
    echo "unknown"
  fi
}

# =====================================================
# 🛠️ INSTALACIÓN DE DEPENDENCIAS
# =====================================================

install_apt_packages() {
  print_header "📦 Instalando paquetes con apt"

  # Actualizar repositorios
  info_msg "Actualizando repositorios..."
  run_cmd "sudo apt-get update" true "Error al actualizar repositorios"

  # Instalar paquetes (usa package_name() para mapear nombres)
  for pkg in "${DEBIAN_BASE_PACKAGES[@]}"; do
    local apt_pkg=$(package_name "$pkg")
    if dpkg -l | grep -q "^ii  $apt_pkg "; then
      info_msg "$apt_pkg ya instalado"
    else
      info_msg "Instalando $apt_pkg..."
      if run_cmd "sudo apt-get install -y $apt_pkg" false "Error al instalar $apt_pkg" true; then
        # Verificar que realmente quedó instalado
        if ! dpkg -l | grep -q "^ii  $apt_pkg "; then
          warn_msg "⚠️  $apt_pkg reporta éxito pero no aparece instalado — quizás no está en los repos"
        fi
      fi
    fi
  done

  # Verificaciones post-install: avisar si algo crítico no quedó
  local missing=()
  is_installed batcat || is_installed bat || missing+=("bat/batcat")
  is_installed eza || missing+=("eza")
  is_installed lsd || missing+=("lsd")
  is_installed gh || missing+=("gh")

  if [ ${#missing[@]} -gt 0 ]; then
    warn_msg "Paquetes opcionales no instalados (pueden no estar en tus repos):"
    for pkg in "${missing[@]}"; do
      warn_msg "  • $pkg"
    done
    info_msg "Si los necesitás, instalalos manualmente o via cargo"
  fi

  success_msg "Paquetes base instalados"
}

# =====================================================
# 🐟 INSTALAR FISH SHELL
# =====================================================

install_fish_debian() {
  print_header "🐟 Instalando Fish Shell"

  # Verificar si ya está instalado
  if is_installed fish; then
    info_msg "Fish ya instalado: $(fish --version)"
    return 0
  fi

  # Añadir repositorio fish-shell si es Ubuntu
  local distro=$(detect_debian_variant)
  
  if [ "$distro" = "ubuntu" ]; then
    info_msg "Añadiendo repositorio fish-shell..."
    
    # Añadir clave GPG
    run_cmd "sudo apt-add-repository ppa:fish-shell/release-3" true "Error al añadir repositorio" true
    
    # Actualizar e instalar
    run_cmd "sudo apt-get update" true "Error al actualizar"
    run_cmd "sudo apt-get install -y fish" false "Error al instalar fish"
  else
    # Instalar desde repositorios base
    run_cmd "sudo apt-get install -y fish" false "Error al instalar fish"
  fi

  if is_installed fish; then
    success_msg "Fish instalado: $(fish --version)"
  else
    error_msg "No se pudo instalar fish"
    return 1
  fi
}

# =====================================================
# 🖥️ INSTALAR NEOVIM
# =====================================================

install_neovim() {
  print_header "🖥️ Instalando Neovim"

  if is_installed nvim; then
    info_msg "Neovim ya instalado: $(nvim --version | head -1)"
    return 0
  fi

  # Versión simple: la del repo. Sin 404, sin FUSE, sin AppImage.
  run_cmd "sudo apt-get install -y neovim" false "Error al instalar neovim"

  if is_installed nvim; then
    success_msg "Neovim instalado: $(nvim --version | head -1)"
  else
    error_msg "Error al instalar Neovim"
    return 1
  fi
}

# =====================================================
# 📦 INSTALAR HERRAMIENTAS DE DESARROLLO
# =====================================================

install_dev_tools() {
  print_header "💻 Instalando herramientas de desarrollo"

  # GitHub CLI
  if is_installed gh; then
    info_msg "GitHub CLI ya instalado"
  else
    info_msg "Instalando GitHub CLI..."
    # Intentar primero vía apt directo (puede estar en universe/contrib)
    if apt-cache show gh &>/dev/null; then
      run_cmd "sudo apt-get install -y gh" false "Error al instalar gh desde apt"
    else
      # Añadir repo oficial de GitHub
      info_msg "Añadiendo repositorio oficial de GitHub CLI..."
      type -p wget > /dev/null || sudo apt-get install -y wget
      type -p gpg > /dev/null || sudo apt-get install -y gpg

      # Usar /etc/apt/keyrings (estándar moderno) con fallback a /usr/share/keyrings
      local keyring_dir="/etc/apt/keyrings"
      sudo install -m 0755 -d "$keyring_dir" 2>/dev/null || keyring_dir="/usr/share/keyrings"
      sudo install -m 0755 -d "$keyring_dir"

      local keyring_file="$keyring_dir/githubcli-archive-keyring.gpg"
      if ! curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee "$keyring_file" > /dev/null; then
        warn_msg "No se pudo descargar la GPG key de GitHub CLI"
      else
        sudo chmod 0644 "$keyring_file"
        echo "deb [arch=$(dpkg --print-architecture) signed-by=$keyring_file] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
        run_cmd "sudo apt-get update && sudo apt-get install -y gh" false "Error al instalar gh"
      fi
    fi
  fi

  # Go
  if [ "$INSTALL_GO" = "Sí" ]; then
    if is_installed go; then
      info_msg "Go ya instalado: $(go version)"
    else
      info_msg "Instalando Go $GO_VERSION..."
      local arch=$(dpkg --print-architecture)
      local go_file="go${GO_VERSION}.linux-${arch}.tar.gz"
      
      run_cmd "wget -O /tmp/go.tar.gz https://go.dev/dl/${go_file}" false "Error al descargar Go"
      run_cmd "sudo rm -rf /usr/local/go && sudo tar -C /usr/local -xzf /tmp/go.tar.gz" false "Error al instalar Go"
      rm -f /tmp/go.tar.gz
      
      export PATH="/usr/local/go/bin:$PATH"
      success_msg "Go instalado: $(go version)"
    fi
  fi

  # Node.js con fnm
  if [ "$INSTALL_NODE" = "Sí" ]; then
    # Instalar fnm
    if is_installed fnm; then
      info_msg "fnm ya instalado"
    else
      info_msg "Instalando fnm..."
      run_cmd "curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell" false "Error al instalar fnm"
      export PATH="$HOME/.local/share/fnm:$PATH"
    fi
    
    # Instalar pnpm
    if is_installed pnpm; then
      info_msg "pnpm ya instalado"
    else
      info_msg "Instalando pnpm..."
      if is_installed npm; then
        run_cmd "npm install -g pnpm" false "Error al instalar pnpm"
      fi
    fi
  fi

  success_msg "Herramientas de desarrollo configuradas"
}

# =====================================================
# 🚀 INSTALACIÓN PRINCIPAL
# =====================================================

main() {
  local distro=$(detect_debian_variant)
  
  if [ "$distro" = "unknown" ]; then
    warn_msg "No se pudo detectar la distro. Intentando instalar de todos modos..."
  else
    info_msg "Distro detectada: $distro"
  fi

  echo
  print_header "🐧 Instalador para Debian/Ubuntu"
  echo

  # Verificar si es root
  if [ "$(id -u)" -eq 0 ]; then
    error_msg "Este script no debe ejecutarse como root"
    echo -e "${YELLOW}Ejecutá el script como usuario normal, te pedirá sudo cuando sea necesario${RESET}"
    exit 1
  fi

  # Instalación
  setup_directories
  install_apt_packages
  install_fish_debian
  install_neovim
  select_language_tools
  install_dev_tools
  clone_dotfiles_repo
  install_additional_tools
  install_rust
  stow_dotfiles
  install_tmux_plugins
  set_default_shell
  
  # Secondary stow pass with verbose output
  if [ -f "$DOTFILES_PATH/stow-sync.sh" ]; then
    info_msg "Ejecutando stow-sync.sh..."
    bash "$DOTFILES_PATH/stow-sync.sh"
  fi
  
  cleanup

  print_header "🎉 ¡Instalación completada!"
  echo -e "${BOLD}${GREEN}Para aplicar los cambios, ejecutá:${RESET}"
  echo -e "  ${YELLOW}exec fish${RESET}"
  echo
}

# Ejecutar si se llama directamente (no al source)
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
