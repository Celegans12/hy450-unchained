#!/bin/bash
# Give the Colab CLI a place to keep its login in WSL (no OS keyring there): keyrings.alt file backend,
# readable only by this user. Remove with 'colab logout' (and ~/.local/share/python_keyring/).
set -e
V=~/tools/colab-cli-venv
$V/bin/pip install -q keyrings.alt
mkdir -p ~/.config/python_keyring ~/.local/share/python_keyring
cat > ~/.config/python_keyring/keyringrc.cfg <<'EOF'
[backend]
default-keyring=keyrings.alt.file.PlaintextKeyring
EOF
chmod 700 ~/.local/share/python_keyring ~/.config/python_keyring
$V/bin/python -c 'import keyring; print("keyring backend:", keyring.get_keyring())'
