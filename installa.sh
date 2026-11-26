#!/bin/bash
# imac11-1-radeon - driver radeon corretto per iMac 27" fine 2009 (iMac11,1)
# Compila il modulo radeon modificato e lo installa per un kernel.
#
# Uso:  sudo bash installa.sh [versione-kernel]   (predefinito: il kernel in uso)
#       sudo bash installa.sh togli [versione-kernel]
#
# Build the patched radeon module and install it for a kernel.
# Usage: sudo bash installa.sh [kernel-version] | sudo bash installa.sh togli [kernel-version]
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$DIR/radeon"

[ "$(id -u)" = 0 ] || { echo "Serve sudo / needs sudo: sudo bash $0"; exit 1; }
[ "$(cat /sys/class/dmi/id/product_name 2>/dev/null)" = "iMac11,1" ] || {
    echo "Questo non e' un iMac11,1. / This is not an iMac11,1."; exit 1; }

if [ "$1" = "togli" ] || [ "$1" = "remove" ]; then
    K="${2:-$(uname -r)}"
    rm -f "/lib/modules/$K/updates/radeon.ko"
    depmod -a "$K"; update-initramfs -u -k "$K"
    echo "Rimosso: torna il driver originale di $K. / Removed: back to stock driver."
    exit 0
fi

K="${1:-$(uname -r)}"
[ -d "/lib/modules/$K/build" ] || {
    echo "Mancano gli header di $K / missing headers for $K (linux-headers-$K)."; exit 1; }
command -v make >/dev/null && command -v gcc >/dev/null || apt-get install -y build-essential

echo "== Compilo per $K / building for $K"
make -s -j"$(nproc)" -C "/lib/modules/$K/build" M="$SRC" clean >/dev/null 2>&1 || true
make -s -j"$(nproc)" -C "/lib/modules/$K/build" M="$SRC" modules
modinfo -F vermagic "$SRC/radeon.ko" | grep -q "^$K " || {
    echo "Il modulo non corrisponde a $K / module does not match $K."; exit 1; }

echo "== Installo / installing"
mkdir -p "/lib/modules/$K/updates"
install -m 0644 "$SRC/radeon.ko" "/lib/modules/$K/updates/radeon.ko"
depmod -a "$K"
update-initramfs -u -k "$K"
echo "Opzioni iMac / iMac options: $(modinfo -k "$K" -p radeon | grep -c '^imac_') (attese/expected 5)"
echo
echo "Fatto. Avvia $K SENZA 'nomodeset' e SENZA 'splash' (vedi README)."
echo "Done. Boot $K WITHOUT 'nomodeset' and WITHOUT 'splash' (see README)."
