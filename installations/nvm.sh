#! /bin/bash

printf "[+] Installing NVM\n"
nvm_version=$(curl -sq https://api.github.com/repos/nvm-sh/nvm/releases/latest | jq -r '.tag_name')
export NVM_DIR="$HOME/.config/nvm"
mkdir -p "$NVM_DIR"
curl -s -o- "https://raw.githubusercontent.com/nvm-sh/nvm/$nvm_version/install.sh" | PROFILE=/dev/null bash

export NVM_DIR="$HOME/.config/nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completio
nvm install --no-progress --lts

printf "[+] NVM installed in %s (loaded by ~/.profile)\n" "$NVM_DIR"
