#! /bin/bash

printf "[+] Installing GoLang\n"

case "$(uname -m)" in
    x86_64|amd64)   go_arch="amd64" ;;
    aarch64|arm64)  go_arch="arm64" ;;
    armv6l|armv7l)  go_arch="armv6l" ;;
    i386|i686)      go_arch="386" ;;
    *)
        printf "[!] Unsupported architecture for Go: %s\n" "$(uname -m)"
        exit 1
        ;;
esac
printf "[+] Detected architecture: %s\n" "$go_arch"

go_version=$(curl -s https://go.dev/VERSION?m=text | head -n 1)
go_tar="$go_version.linux-$go_arch.tar.gz"

wget -q "https://go.dev/dl/$go_tar" || { printf "[!] Download failed: %s\n" "$go_tar"; exit 1; }
tar -xf "$go_tar"
rm -rf $HOME/.local/go
mkdir -p $HOME/.local/bin
mv -f go $HOME/.local/
ln -sf $HOME/.local/go/bin/go $HOME/.local/bin/go
rm -rf "$go_tar"
