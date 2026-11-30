#!/system/bin/sh
# The custom kernel's Novatek NT36672C driver cannot parse the stock firmware files on F.11, which
# start with an 80-byte Oplus "FwUp" header (payload size at offset 12) and end with a signature.
# The chip then stays on the kernel's built-in fallback firmware and reports no touches.
#
# On every boot: for each stock FwUp-wrapped firmware in the panel directory, extract the raw
# payload from the phone's own file (once, cached in the module dir) and bind-mount it over the
# original. Nothing is written to /odm; removing the module undoes everything.
MODDIR=${0%/*}
FWDIR=/odm/firmware/tp/20682
CACHE=$MODDIR/firmware
LOG=$MODDIR/last.log

mkdir -p "$CACHE"
: > "$LOG"
for src in "$FWDIR"/FW_NT36672C_*.bin; do
  [ -f "$src" ] || continue
  name=${src##*/}
  out=$CACHE/$name
  if [ ! -s "$out" ]; then
    [ "$(head -c 4 "$src")" = "FwUp" ] || { echo "$name: no FwUp header, left alone" >> "$LOG"; continue; }
    size=$(od -An -tu4 -j12 -N4 "$src" | tr -d ' ')
    case $size in ''|*[!0-9]*) echo "$name: bad size field" >> "$LOG"; continue ;; esac
    # Payload sizes are multiples of 4 KiB, so 16-byte blocks keep dd fast and exact.
    dd if="$src" of="$out.tmp" bs=16 skip=5 count=$((size / 16)) 2>/dev/null
    if [ "$(stat -c %s "$out.tmp")" = "$size" ]; then
      mv "$out.tmp" "$out"
    else
      rm -f "$out.tmp"; echo "$name: extract failed" >> "$LOG"; continue
    fi
  fi
  chcon u:object_r:vendor_file:s0 "$out"
  mount -o bind "$out" "$src" && echo "$name: overlaid ($(stat -c %s "$out") bytes)" >> "$LOG"
done
