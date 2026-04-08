#!/bin/bash
set -euo pipefail

# ==============================================================================
# myllm installer
# Interactive installation script for myllm CLI tool
# ==============================================================================

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Configuration
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/myllm"
CONFIG_FILE="$CONFIG_DIR/config.toml"

# Installation variables (set during interaction phase)
INSTALL_DIR=""
INSTALL_JQ=false
INSTALL_CURL=false
INSTALL_LINGUA=false

# ==============================================================================
# Helper Functions
# ==============================================================================

print_header() {
    echo -e "${BLUE}================================${NC}"
    echo -e "${BLUE}     myllm Installation${NC}"
    echo -e "${BLUE}================================${NC}"
    echo ""
}

print_section() {
    echo ""
    echo -e "${BLUE}$1${NC}"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}Error: $1${NC}"
}

# Detect architecture for whichlang-cli downloads
detect_arch() {
    local os=""
    local arch=""

    case "$OSTYPE" in
        darwin*) os="darwin" ;;
        linux*) os="linux" ;;
        *) echo "unsupported"; return ;;
    esac

    case "$(uname -m)" in
        x86_64) arch="amd64" ;;
        arm64|aarch64) arch="arm64" ;;
        *) echo "unsupported"; return ;;
    esac

    echo "${os}-${arch}"
}

# Check if command exists
command_exists() {
    command -v "$1" &>/dev/null
}

# Detect package manager
detect_package_manager() {
    if command_exists brew; then
        echo "brew"
    elif command_exists apt-get; then
        echo "apt-get"
    elif command_exists yum; then
        echo "yum"
    else
        echo ""
    fi
}

# ==============================================================================
# Phase 1: Interactive Questions
# ==============================================================================

ask_all_questions() {
    print_header

    # 1. Check prerequisites
    print_section "Checking prerequisites..."
    local bash_version="${BASH_VERSION%%.*}"
    if [[ "$bash_version" -lt 3 ]]; then
        print_error "Bash version 3.2 or newer required (found: $BASH_VERSION)"
        exit 1
    fi
    print_success "Bash version $BASH_VERSION"

    # Check jq
    if ! command_exists jq; then
        local pkg_mgr
        pkg_mgr=$(detect_package_manager)
        if [[ -z "$pkg_mgr" ]]; then
            print_error "jq is required but not installed, and no package manager found"
            echo "Please install jq manually and run this installer again"
            exit 1
        fi

        echo "jq is required for JSON parsing"
        read -p "Install jq via $pkg_mgr? (y/n) " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            INSTALL_JQ=true
            print_success "Will install jq"
        else
            print_error "jq is required to proceed"
            exit 1
        fi
    else
        print_success "jq is already installed"
    fi

    # Check curl
    if ! command_exists curl; then
        local pkg_mgr
        pkg_mgr=$(detect_package_manager)
        if [[ -z "$pkg_mgr" ]]; then
            print_error "curl is required but not installed, and no package manager found"
            echo "Please install curl manually and run this installer again"
            exit 1
        fi

        echo "curl is required for API calls"
        read -p "Install curl via $pkg_mgr? (y/n) " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            INSTALL_CURL=true
            print_success "Will install curl"
        else
            print_error "curl is required to proceed"
            exit 1
        fi
    else
        print_success "curl is already installed"
    fi

    # 2. Installation destination
    print_section "Installation Destination"
    echo "Where would you like to install myllm?"
    echo "  1) /usr/local/bin (system-wide, requires sudo)"
    echo "  2) ~/.local/bin (user-only, no sudo)"
    echo ""
    read -p "Enter choice [1-2]: " -n 1 -r
    echo ""

    case "$REPLY" in
        1)
            INSTALL_DIR="/usr/local/bin"
            print_success "Selected: $INSTALL_DIR"
            echo ""
            echo "Requesting sudo access for installation..."
            sudo -v
            print_success "Sudo access granted"
            ;;
        2)
            INSTALL_DIR="$HOME/.local/bin"
            print_success "Selected: $INSTALL_DIR"
            ;;
        *)
            print_error "Invalid choice"
            exit 1
            ;;
    esac

    # 3. Optional dependencies
    print_section "Optional Dependencies"

    # whichlang-cli
    echo ""
    echo "whichlang-cli provides automatic language detection for translation."
    echo "Without it, myllm will assume English as the default source language."
    echo ""
    if command_exists whichlang-cli; then
        print_success "whichlang-cli is already installed"
    else
        read -p "Install whichlang-cli? (y/n) " -n 1 -r
        echo ""
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            INSTALL_LINGUA=true
            print_success "Will install whichlang-cli"
        else
            print_warning "whichlang-cli will not be installed"
        fi
    fi

    echo ""
    echo -e "${BLUE}All questions completed. Starting installation...${NC}"
    echo ""
}

# ==============================================================================
# Phase 2: Execution (no further prompts)
# ==============================================================================

execute_installation() {
    local pkg_mgr
    pkg_mgr=$(detect_package_manager)

    # Install required dependencies
    if [[ "$INSTALL_JQ" == true ]]; then
        print_section "Installing jq..."
        case "$pkg_mgr" in
            brew)
                brew install jq
                ;;
            apt-get)
                sudo apt-get update
                sudo apt-get install -y jq
                ;;
            yum)
                sudo yum install -y jq
                ;;
        esac
        if command_exists jq; then
            print_success "jq installed successfully"
        else
            print_error "jq installation failed"
            exit 1
        fi
    fi

    if [[ "$INSTALL_CURL" == true ]]; then
        print_section "Installing curl..."
        case "$pkg_mgr" in
            brew)
                brew install curl
                ;;
            apt-get)
                sudo apt-get update
                sudo apt-get install -y curl
                ;;
            yum)
                sudo yum install -y curl
                ;;
        esac
        if command_exists curl; then
            print_success "curl installed successfully"
        else
            print_error "curl installation failed"
            exit 1
        fi
    fi

    # Install optional dependencies
    if [[ "$INSTALL_LINGUA" == true ]]; then
        print_section "Installing whichlang-cli..."
        local arch
        arch=$(detect_arch)

        if [[ "$arch" == "unsupported" ]]; then
            print_warning "Unsupported architecture for whichlang-cli auto-install"
            print_warning "Please install manually from: https://github.com/rinodrops/whichlang-cli/releases"
        else
            local version="0.1.1"
            local url="https://github.com/rinodrops/whichlang-cli/releases/download/v${version}/whichlang-cli-${version}-${arch}.tar.gz"
            local tmpdir
            tmpdir=$(mktemp -d)

            echo "Downloading whichlang-cli ${version} for ${arch}..."
            if curl -fsSL "$url" -o "$tmpdir/whichlang-cli.tar.gz"; then
                tar -xzf "$tmpdir/whichlang-cli.tar.gz" -C "$tmpdir"

                if [[ "$INSTALL_DIR" == "/usr/local/bin" ]]; then
                    sudo install -m 755 "$tmpdir/whichlang-cli" "$INSTALL_DIR/whichlang-cli"
                else
                    install -m 755 "$tmpdir/whichlang-cli" "$INSTALL_DIR/whichlang-cli"
                fi

                rm -rf "$tmpdir"

                if command_exists whichlang-cli; then
                    print_success "whichlang-cli installed successfully"
                else
                    print_warning "whichlang-cli installation may have failed"
                fi
            else
                print_warning "Failed to download whichlang-cli"
                rm -rf "$tmpdir"
            fi
        fi
    fi

    # Install myllm script
    print_section "Installing myllm..."

    # Detect if running from local directory or remote
    local script_dir
    script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

    local myllm_tmpdir=""
    local myllm_source=""
    if [[ -f "$script_dir/myllm" ]]; then
        # Local installation
        myllm_source="$script_dir/myllm"
    else
        # Remote installation - download from GitHub
        print_warning "myllm script not found locally, downloading from GitHub..."
        myllm_tmpdir=$(mktemp -d)
        local url="https://raw.githubusercontent.com/rinodrops/myllm-cli/main/myllm"

        if curl -fsSL "$url" -o "$myllm_tmpdir/myllm"; then
            myllm_source="$myllm_tmpdir/myllm"
        else
            print_error "Failed to download myllm script"
            rm -rf "$myllm_tmpdir"
            exit 1
        fi
    fi

    # Create installation directory if needed
    if [[ ! -d "$INSTALL_DIR" ]]; then
        if [[ "$INSTALL_DIR" == "/usr/local/bin" ]]; then
            sudo mkdir -p "$INSTALL_DIR"
        else
            mkdir -p "$INSTALL_DIR"
        fi
    fi

    # Install the script
    if [[ "$INSTALL_DIR" == "/usr/local/bin" ]]; then
        sudo install -m 755 "$myllm_source" "$INSTALL_DIR/myllm"
    else
        install -m 755 "$myllm_source" "$INSTALL_DIR/myllm"
    fi

    [[ -n "$myllm_tmpdir" ]] && rm -rf "$myllm_tmpdir"
    print_success "myllm installed to $INSTALL_DIR/myllm"

    # Create config directory and copy config file
    print_section "Setting up configuration..."
    mkdir -p "$CONFIG_DIR"

    if [[ ! -f "$CONFIG_FILE" ]]; then
        local config_tmpdir=""
        local config_source=""
        if [[ -f "$script_dir/config/config.toml" ]]; then
            config_source="$script_dir/config/config.toml"
        else
            # Download from GitHub
            config_tmpdir=$(mktemp -d)
            local url="https://raw.githubusercontent.com/rinodrops/myllm-cli/main/config/config.toml"

            if curl -fsSL "$url" -o "$config_tmpdir/config.toml"; then
                config_source="$config_tmpdir/config.toml"
            else
                print_warning "Failed to download default config.toml"
                rm -rf "$config_tmpdir"
                config_tmpdir=""
                config_source=""
            fi
        fi

        if [[ -n "$config_source" ]]; then
            cp "$config_source" "$CONFIG_FILE"
            [[ -n "$config_tmpdir" ]] && rm -rf "$config_tmpdir"
            print_success "Configuration file created at $CONFIG_FILE"
        else
            print_warning "You'll need to create config.toml manually at $CONFIG_FILE"
        fi
    else
        print_warning "Configuration file already exists: $CONFIG_FILE"
        echo "  (Skipping to preserve existing configuration)"
    fi

    # Check if ~/.local/bin is in PATH
    if [[ "$INSTALL_DIR" == "$HOME/.local/bin" ]]; then
        if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
            echo ""
            print_warning "~/.local/bin is not in your PATH"
            echo ""
            echo "Add the following to your ~/.bashrc or ~/.zshrc:"
            echo "    export PATH=\"\$HOME/.local/bin:\$PATH\""
            echo ""
        fi
    fi
}

# ==============================================================================
# Main
# ==============================================================================

main() {
    ask_all_questions
    execute_installation

    # Success message
    echo ""
    echo -e "${GREEN}================================${NC}"
    echo -e "${GREEN}  Installation complete!${NC}"
    echo -e "${GREEN}================================${NC}"
    echo ""
    echo "Usage:"
    echo "  myllm help             Show help"
    echo "  myllm list             List available tasks"
    echo "  myllm translate \"text\" Translate with auto-detection"
    echo ""
    echo "Configuration:"
    echo "  Edit $CONFIG_FILE to customize tasks and settings"
    echo ""
    echo "For more information, see README.md"
}

main "$@"
