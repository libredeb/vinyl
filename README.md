# Vinyl - A Fullscreen Music Experience

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPL%203.0--or--later-green.svg)](https://opensource.org/licenses/GPL-3.0)
[![Code Style](https://img.shields.io/badge/code%20style-Vala-purple.svg)](https://wiki.gnome.org/Projects/Vala)

![icon](https://cdn.jsdelivr.net/gh/libredeb/vinyl@main/data/icons/128/vinyl.svg)

A desktop music player that provides a beautiful, fullscreen interface to your music library. It's built for those who appreciate a clean aesthetic and intuitive control. Whether you prefer using your keyboard or a gamepad, Vinyl offers a seamless way to navigate your tunes without ever needing to reach for a mouse.

We created Vinyl for music lovers who want to truly connect with their music, bringing back the intentionality of listening to a record.

![screenshot1](https://cdn.jsdelivr.net/gh/libredeb/vinyl@main/data/screenshot.png)

![screenshot2](https://cdn.jsdelivr.net/gh/libredeb/vinyl@main/data/screenshot2.png)

![screenshot3](https://cdn.jsdelivr.net/gh/libredeb/vinyl@main/data/screenshot3.png)

![screenshot4](https://cdn.jsdelivr.net/gh/libredeb/vinyl@main/data/screenshot4.png)

## Compilation

   1. Install dependencies:
   * For Debian 12 (Bookworm) / Debian 13 (Trixie) / Ubuntu:
      ```sh
      sudo apt-get install meson ninja-build valac libvala-*-dev libgee-0.8-dev libsdl2-dev libsdl2-image-dev libsdl2-ttf-dev libtagc0-dev libsqlite3-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libgdk-pixbuf-2.0-dev gettext python3 python3-wheel python3-setuptools
      ```
   * For Fedora 43/44:
      ```sh
      sudo dnf install meson ninja-build vala libvala-devel libgee-devel sdl2-compat-devel SDL2_image-devel SDL2_ttf-devel taglib-devel sqlite-devel gstreamer1-devel gstreamer1-plugins-base-devel gdk-pixbuf2-devel gettext python3 python3-wheel python3-setuptools
      ```
   * For Arch Linux:
      ```sh
      sudo pacman -Sy meson ninja vala libgee sdl2 sdl2_image sdl2_ttf taglib sqlite gstreamer gst-plugins-base-libs gdk-pixbuf2 gettext python python-wheel python-setuptools
      ```
   2. Clone this repository into your machine
      ```sh
      git clone https://github.com/libredeb/vinyl.git
      cd vinyl/
      ```
   3. Create a build folder:
      ```sh
      meson setup build --prefix=/usr
      ```
   4. Compile Vinyl:
      ```sh
      cd build
      ninja
      ```
   5. Install Vinyl in the system:
      ```sh
      sudo ninja install
      ```
   6. (OPTIONAL) Uninstall Vinyl:
      ```sh
      sudo ninja uninstall
      ```

## Usage

By default Vinyl launches in fullscreen. To run in windowed mode pass the `-w` or `--windowed` flag:

```sh
io.github.libredeb.vinyl --windowed
```

## Music library

Music is read from **one** root directory, which is `XDG_MUSIC_DIR` (the music user directory) typically `~/Music`.

### Where files live

| Purpose | Location |
|--------|----------|
| Library database | `$XDG_DATA_HOME/vinyl/library.db` (typically `~/.local/share/vinyl/library.db`) |
| Cover art cache | `$XDG_CACHE_HOME/vinyl/covers` (typically `~/.cache/vinyl/covers`) |

The data directory is created automatically when the database is first opened.

### Supported music formats

- `.mp3`
- `.flac`
- `.ogg`
- `.wav`

## Translations

Vinyl uses [Gettext](https://www.gnu.org/software/gettext/) for internationalization (i18n). Translation files live in the `po/` directory.

### Generating the translation template (.pot)

After building, generate or update the `.pot` template from the source strings:

```sh
cd build
ninja io.github.libredeb.vinyl-pot
```

### Updating existing translations (.po)

To update all `.po` files with new/changed strings from the `.pot` template:

```sh
cd build
ninja io.github.libredeb.vinyl-update-po
```

### Adding a new language

1. Add the language code (e.g. `ja` for Japanese) to `po/LINGUAS`.
2. Run the update command above to generate the new `.po` file.
3. Translate the strings in `po/<code>.po`.

### Currently supported languages

| Language | Code |
|----------|------|
| Spanish | `es` |
| German | `de` |
| French | `fr` |
| Italian | `it` |
| Portuguese | `pt` |

## Developer Section

### Linting

To lint Vala code, you can use [vala-lint](https://github.com/vala-lang/vala-lint), a tool designed to detect potential issues and enforce coding style in Vala projects.

Read the instructions to install it on your local machine.

**Usage**

Run `io.elementary.vala-lint` command in your project source code directory:

```sh
io.elementary.vala-lint src/
```

### Validating AppStream Syntax

To ensure your [AppStream XML file](data/io.github.libredeb.vinyl.metainfo.xml.in) is correctly structured, use the `appstreamcli` tool from the [AppStream project](https://www.freedesktop.org/software/appstream/docs/).

**Installation**

```sh
sudo apt install appstream
```

**Usage**

Run the following command to validate the syntax of your AppStream XML file:

```sh
appstreamcli validate --pedantic data/io.github.libredeb.vinyl.metainfo.xml.in
```

## License

This project is licensed under the GNU General Public License v3.0 or later - see the [COPYING](COPYING) file for details.

⭐ If you like Vinyl, leave me a star on GitHub!