# duolog

A drop-in replacement for the everyday parts of `dialog(1)`, with animations nobody asked for.

| | |
|---|---|
| ![calm](demo/calm.gif) | ![danger](demo/danger.gif) |
| ![storm](demo/storm.gif) | ![pony](demo/pony.gif) |

## Install

You need:

- [rust-script](https://rust-script.org) and Rust 1.88 or newer
- a C compiler, because Lua is built from source (macOS: `xcode-select --install`, Ubuntu: `sudo apt install build-essential`)
- a terminal with 24-bit color

```sh
brew install rust-script   # brings Rust along; or: cargo install rust-script
git clone https://github.com/alexshawnee/duolog.git
cd duolog
make install
```

This puts `duolog` into `~/.local/bin` and the themes into `~/.config/duolog/themes`. Make sure `~/.local/bin` is in your `PATH`, and `~/.cargo/bin` too if you installed rust-script with `cargo`. The first run downloads the libraries and compiles for about 20 seconds, after that it starts instantly. `make uninstall` removes the script and its themes.

Tested on macOS and Ubuntu 26.04. Windows is not supported: duolog needs `/dev/tty`, just like the scripts that call `dialog`.

## Use

Replace `dialog` with `duolog` in your script:

```sh
choice=$(duolog --title "Cleanup" --checklist "What do we delete?" 0 0 0 \
  cache "Build cache" on \
  logs  "Old logs"    off 2>&1 >/dev/tty)
```

Supported boxes: `menu`, `checklist`, `radiolist`, `yesno`, `msgbox`, `infobox`, `inputbox`, `passwordbox`, `gauge`, `textbox`. Anything unsupported fails with an error instead of guessing. `duolog --help` has the full list.

## Themes

```sh
DUOLOG_THEME=danger duolog --yesno "Drop the database?" 0 0
```

`calm` (default) and `danger` are built in. `classic`, `storm`, `pony`, `cipher`, `america`, `dubai`, `ufo`, `tao`, `train`, `haiku`, `winter`, `glitch`, `origami`, `hamster` and `claude` are files. `DUOLOG_FX=off` turns the animations off, `DUOLOG_SPEED=0.5` slows them down by half, `DUOLOG_SPEED=2` doubles the speed (0.1 to 10).

`classic` is for those who miss the blue screen with a gray window: only the background moves, and the window closes at once.

`hamster` is best with `--gauge`: the closer to 100%, the faster it runs.

Without 24-bit color `duolog` falls back to 256 colors. If your terminal has it but `duolog` does not notice, which is common over ssh, set `COLORTERM=truecolor`. `NO_COLOR` is respected.

`claude` is what Claude drew when I asked what represents it: not a face, but attention moving between words. The way the last phrase comes together was my idea, the rest is its own answer. It does not speak for Anthropic, and I claim no rights to it.

To make your own, start from an existing one and edit it, no recompiling:

```sh
duolog --print-theme danger > ~/.config/duolog/themes/mine.lua
DUOLOG_THEME=mine duolog --msgbox "Hello" 0 0
```

A theme is a single Lua file. It runs in a sandbox with no access to files, the network or the system, and with time and memory limits.

## Why a script and not a binary?

It's the 21st century, what binary? If you want one, ask an AI to build it for you. Same if you want something changed.

## Contributing

Please fork it and fix it there. That's the default. Issues and pull requests get picked up when there is time, desire and a really good reason.

## License

[MIT](LICENSE)

## Thanks

To the people behind [ratatui](https://ratatui.rs), [crossterm](https://github.com/crossterm-rs/crossterm), [mlua](https://github.com/mlua-rs/mlua), [Lua](https://www.lua.org) and [rust-script](https://rust-script.org), who did the hard part. To Thomas Dickey for [dialog](https://invisible-island.net/dialog/), the original. And to [Anthropic](https://www.anthropic.com): duolog was written with Claude Code.
