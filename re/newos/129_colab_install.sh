#!/bin/bash
# Install Google's official Colab CLI (PyPI google-colab-cli) into its own venv in WSL; link 'colab' into ~/.local/bin.
set -e
V=~/tools/colab-cli-venv
python3 --version
if [ ! -x $V/bin/colab ]; then
  python3 -m venv $V
  $V/bin/pip install -q --upgrade pip
  $V/bin/pip install -q google-colab-cli
fi
mkdir -p ~/.local/bin; ln -sf $V/bin/colab ~/.local/bin/colab
$V/bin/pip show google-colab-cli | grep -E '^(Name|Version|Home-page|Author|License)'
~/.local/bin/colab version
~/.local/bin/colab --help | head -30
