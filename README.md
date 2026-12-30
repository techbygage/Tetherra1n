# tetherra1n

A boot menu with a DFU helper for tethered iPhones. Experimental.

This project was made with help from Claude (AI).

## Platforms

Made for **Linux and macOS**. macOS support has not been tested yet. Windows is not supported.

## Options

| Option | Phones | What it does |
| --- | --- | --- |
| 1 | iPhone 5c | Tethered boot with [5c6-Fixed](https://github.com/techbygage/5c6-Fixed) |
| 2 | iPhone SE (1st gen), 6s, 6s Plus | Command-line boot using [Skeuse Manager](https://github.com/KiwiOnGit/SkeuseManager) |
| 3 | iPhone 6s and 7 families | Tethered boot with [yigitzra1n](https://github.com/yigitocak0-sys/yigitzra1n) |

Your phone must already be set up with the matching tool. Setting a phone up can erase it.

## Dependencies

### Linux (Ubuntu 24.04 or newer)

```sh
sudo apt update
sudo apt install git usbutils python3
```

### macOS

Install [Homebrew](https://brew.sh), then:

```sh
xcode-select --install
brew install git jq pkg-config libplist libzip openssl@3 libarchive python
```

Each boot tool may install or ask for more dependencies of its own.

## Usage

```sh
git clone https://github.com/techbygage/tetherra1n
cd tetherra1n
bash bootmenu.sh
```

1. Connect one iPhone with a USB data cable.
2. Choose 1, 2 or 3.
3. Follow the DFU helper. If the phone is already in DFU, the button steps are skipped.
4. When the boot tool finishes, choose `B` to boot another device or `Q` to quit.

The tools are expected in `~/Downloads`. A missing one is cloned there.

## Boot files

No boot files are included.

- **5c6:** keep your original `~/Downloads/5c6-fixed` folder, including `runtime/`. A fresh clone cannot boot a phone you already flashed.
- **Skeuse:** install with Skeuse Manager first and keep its saved files in `~/Downloads/SkeuseManager`, or add your own.
