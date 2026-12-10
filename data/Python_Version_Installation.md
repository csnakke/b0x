# Python Version Installation

```bash
uv python install 3.10.19 # If you want to install Python-3.10.19
ln -sf $HOME/.local/bin/python3.10 $HOME/.local/bin/python

OR

uv venv py310 --python 3.10.19
source ./py310/bin/activate
uv pip install -U pip
```