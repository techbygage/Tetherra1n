#!/usr/bin/env bash
# One menu for three boot tools. Each works only with its own phones.
D="$HOME/Downloads"
run() { # folder repo script args...
    local dir="$D/$1" repo=$2; shift 2
    [ -d "$dir" ] || git clone "$repo" "$dir" || return 1
    (cd "$dir" && bash "$@")
}
in_dfu() { if [ "$(uname)" = Darwin ]; then ioreg -p IOUSB | grep -q "(DFU Mode)"; else lsusb -d 05ac:1227 >/dev/null 2>&1; fi; }
step() { # count down, stop as soon as DFU appears
    local i; for ((i=$1; i>0; i--)); do
        in_dfu && return 0
        echo -n "$i "; sleep 1
    done; echo; in_dfu
}
dfu() { # second button: HOME, or VOL DOWN on iPhone 7
    local btn=$1 r
    [ "$(uname)" = Darwin ] || command -v lsusb >/dev/null || { echo "lsusb missing; enter DFU yourself."; read -r -p "Press Enter when ready: "; return; }
    while ! in_dfu; do
        echo; echo "* DFU Mode Helper - Get ready to enter DFU mode."
        echo "* If you already know how to enter DFU mode, you may do so right now before continuing."
        read -r -p "[Input] Select Y to continue, N to exit (Y/n): " r || exit 1
        case "$r" in [Nn]*) exit 0 ;; esac
        in_dfu && break
        echo "* Get ready..."; step 3 && break
        echo "* Hold TOP and $btn buttons."; step 8 && break
        echo "* Release TOP button and keep holding $btn button."; step 8 && break
        step 3 || echo "[Error] DFU mode not detected. Retry."
    done
    echo; echo "[Log] Found device in DFU mode."
    echo -n "Booting in "; for r in 3 2 1; do echo -n "$r "; sleep 1; done; echo
}
skeuse_boot() {
    # Boots a phone already set up once with SkeuseManager's full installer (launch.sh).
    # Calls the same restore.Restorer(...).boot() code the GUI's "Boot my phone" button
    # uses, through a small headless script written out below, so the Tk window never opens.
    local dir="$D/SkeuseManager"
    [ -d "$dir" ] || git clone https://github.com/KiwiOnGit/SkeuseManager "$dir" || return 1
    write_skeuse_boot_cli "$dir/skeuse_boot_cli.py"
    local dev_env=()
    if [ "$1" = 6s ]; then dev_env=(SKEUSE_DEVICE=6s); fi
    if [ "$1" = 6splus ]; then dev_env=(SKEUSE_DEVICE=6splus); fi
    (cd "$dir" && env "${dev_env[@]}" python3 skeuse_boot_cli.py)
}
write_skeuse_boot_cli() { # path -> writes the embedded python script there
cat > "$1" <<'PYEOF'
#!/usr/bin/env python3
"""Command-line 'Boot my phone' for Skeuse Manager: tethered-boots a phone that was already
set up once with the full installer (launch.sh). Doesn't open the Tk GUI at all.

Run from inside a SkeuseManager checkout:
    python3 skeuse_boot_cli.py            # iPhone SE
    SKEUSE_DEVICE=6s python3 skeuse_boot_cli.py
    SKEUSE_DEVICE=6splus python3 skeuse_boot_cli.py
"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from skeuse_installer import core, devices, restore, stages  # noqa: E402


class Cancelled(Exception):
    pass


class HeadlessUI:
    """Just enough of gui.App's interface for stages.BootOnly to run with plain prints/input."""

    def begin_run(self, kind):
        print(f"== {kind} ==")

    def headline(self, title, sub=""):
        print(f"\n*** {title} ***" + (f"\n{sub}" if sub else ""))

    def log(self, s):
        print(s)

    def set_subs(self, items, active=None):
        if active:
            print(f"[Step] {active}")

    def set_progress(self, pct, text=""):
        if text:
            print(f"  {text}" + (f" ({pct}%)" if pct is not None else ""), end="\r", flush=True)

    def set_skipped(self, _items):
        pass

    def set_step(self, _i):
        pass

    def say(self, title, text):
        print(f"\n[{title}] {text}")

    def confirm(self, title, text, ok_label="OK", cancel_label="Cancel"):
        print(f"\n[{title}] {text}")
        r = input(f"{ok_label}? (y/N): ").strip().lower()
        return r in ("y", "yes")

    def finished(self):
        print("\nDone.")

    def stopped(self):
        print("\nCancelled.")

    def fatal(self, msg):
        print(f"\n[Error] {msg}")

    def dfu_wizard(self):
        """Mirrors gui.DfuWizard's timing: hold Top 3s, Top+Home 10s, release Top keep Home 10s."""
        dev = devices.current()
        pb = dev.power_button
        print(f"\n*** DFU Mode Helper ***")
        print(f"1. Connect the {dev.short} with a USB-A to Lightning cable (not USB-C to Lightning).")
        print("2. Turn the phone completely off.")
        print(f"3. Find the {pb} button and the round HOME button.")
        while True:
            try:
                input("Press Enter to start the countdown (Ctrl+C cancels): ")
            except (KeyboardInterrupt, EOFError):
                raise Cancelled()
            phases = [(3, f"Hold {pb}"), (10, f"Keep holding {pb} and also hold HOME"),
                      (10, f"Let go of {pb}, keep holding HOME")]
            ok = False
            for secs, label in phases:
                print(label)
                for i in range(secs, 0, -1):
                    if core.device_mode() in ("dfu", "pwned-dfu"):
                        ok = True
                        break
                    print(f"  {i}  ", end="\r", flush=True)
                    time.sleep(1)
                if ok:
                    break
            print()
            if ok or core.device_mode() in ("dfu", "pwned-dfu"):
                print("Found the phone in DFU mode.")
                return
            print("[Error] DFU mode not detected.")
            if input("Retry? (Y/n): ").strip().lower().startswith("n"):
                raise Cancelled()


def main():
    if "SKEUSE_DEVICE" not in os.environ:
        print("Using the saved device from the last full install (set SKEUSE_DEVICE=6s or "
              "SKEUSE_DEVICE=6splus to override).")
    ui = HeadlessUI()
    state = core.State()
    pipe = stages.BootOnly(ui, state)
    try:
        pipe.run()  # call directly; don't .start() a Thread, this IS the script's only thread
    except Cancelled:
        print("\nCancelled.")
        sys.exit(130)


if __name__ == "__main__":
    main()
PYEOF
}
trap ':' INT # Ctrl+C stops the running boot tool, then shows the menu again
while true; do
echo "1) iPhone 5c            - 5c6 tethered boot"
echo "2) SE (1st gen) / 6s    - Skeuse boot (command line, no GUI)"
echo "3) 6s / 7 families      - yigitzra1n tethered boot"
read -r -p "Choose 1-3: " n
case "$n" in
    1) dfu HOME && run 5c6-fixed https://github.com/techbygage/5c6-Fixed tool.sh boot ;;
    2) read -r -p "Which phone - SE, 6s or 6s Plus? [SE/6s/6splus]: " which
       case "$which" in
           6s|6S) dfu HOME && skeuse_boot 6s ;;
           6splus|6SPLUS|"6s plus"|"6S Plus") dfu HOME && skeuse_boot 6splus ;;
           *) dfu HOME && skeuse_boot se ;;
       esac ;;
    3) read -r -p "Is it an iPhone 7 or 7 Plus? [y/N] " seven
       case "$seven" in [Yy]*) dfu "VOL DOWN" ;; *) dfu HOME ;; esac
       run yigitzra1n https://github.com/yigitocak0-sys/yigitzra1n yigitzra1n.sh boot ;;
    *) echo "Nothing selected." ;;
esac
    echo
    read -r -p "[Input] B) Boot another device  Q) Quit: " again || break
    case "$again" in [Qq]*) break ;; esac
done
