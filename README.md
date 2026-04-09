# myllm

A personal LLM toolkit for the command line. Select text, pipe it through a named task, get processed output. Supports local models via Ollama and cloud APIs (OpenAI, Anthropic). On macOS, integrates with the clipboard and system notifications.

## Features

- Named tasks driven by user-defined instructions in a single config file
- Translation with automatic language detection via `whichlang-cli`
- Streaming output from all providers
- Works as a standalone CLI or a sourceable library

## Installation

Run the interactive installer:

```bash
bash -c "$(curl -fsSL https://raw.githubusercontent.com/rinodrops/myllm-cli/main/install.sh)"
```

The installer:
- Checks for required dependencies (`jq`, `curl`) and offers to install them
- Installs `myllm` to `/usr/local/bin` or `~/.local/bin`
- Optionally installs `whichlang-cli` for automatic language detection
- Creates `~/.config/myllm/config.toml` from the default template

![Installer screenshot](assets/installer.png)

## Dependencies

### Required

- `bash` v3.2 or newer (compatible with macOS's built-in version)
- `curl`
- `jq`

### Optional

- `whichlang-cli`: automatic language detection for translation (16 languages)

## Usage

![Streaming response demo](assets/dict.gif)

```bash
# Pipe text to a task
echo "draft email text" | myllm polish

# Pass text as an argument
myllm summarize "long article text here"

# Read from clipboard and copy result back (macOS)
myllm polish --with-clipboard

# Translation (auto-detects source language)
echo "こんにちは" | myllm translate
myllm translate --to fr "Hello"

# Show help and list available tasks
myllm --help
myllm version
myllm list
myllm info <task>
```

## Configuration

Edit `~/.config/myllm/config.toml` to configure providers, models, and tasks.

```toml
[general]
default_provider = "ollama"

[providers.ollama]
base_url = "http://localhost:11434"
default_model = "llama3.2"

[tasks.polish]
name = "Polish"
instruction = '''
Improve the clarity and correctness of the provided text.
Output only the revised text, no explanation.
'''
```

Full annotated example: [`config/config.toml`](config/config.toml)
