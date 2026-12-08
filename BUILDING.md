# Building Spectral from source

Spectral is a Free Pascal / Lazarus program. It talks to Ocean Optics
spectrometers through the SeaBreeze library, which it loads at run time.

## Requirements

* Free Pascal 3.2 and Lazarus 4. TAChart and RunTimeTypeInfoControls come with
  Lazarus; four other packages do not:

| | |
| --- | --- |
| [BGRABitmap](https://github.com/bgrabitmap/bgrabitmap) | `bgrabitmap/bgrabitmappack.lpk` |
| [BGRAControls](https://github.com/bgrabitmap/bgracontrols) | `bgracontrols.lpk` |
| [ExtSVGImageList](https://github.com/ovidiopr/ExtSVGImageList) | `component/extsvgimagelist.lpk` |
| [LazScience](https://github.com/ovidiopr/LazScience) | `components/lazscience.lpk` |

Register and compile them once, in this order:

```sh
for lpk in bgrabitmap/bgrabitmap/bgrabitmappack.lpk \
           bgracontrols/bgracontrols.lpk \
           ExtSVGImageList/component/extsvgimagelist.lpk \
           LazScience/components/lazscience.lpk; do
    lazbuild --add-package-link "$lpk"
    lazbuild "$lpk"
done
```

* The two packages of this repository, `components/spectrometers/spectrometers.lpk`
  (hardware layer) and `components/spectrometerdialogs/spectrometerdialogs.lpk`
  (configuration dialog), are found through `src/spectral.lpi`. Install them
  in the Lazarus IDE too to open the forms in the designer.

* SeaBreeze, in the version given in `SEABREEZE_VERSION`, from the releases of
  [ovidiopr/SeaBreeze](https://github.com/ovidiopr/SeaBreeze/releases)
  (`seabreeze-<version>-windows-x64.zip`, or `seabreeze-<version>-<platform>.tar.gz`
  for `linux-amd64`, `linux-arm64` and `macos-arm64`), or built from that
  repository with CMake. On Linux the library needs libusb 0.1
  (`sudo apt install libusb-0.1-4`), and the udev rules in
  `debian/99-oceanoptics.rules` give normal users access to the spectrometers.

## The program

```sh
cd src
lazbuild --build-mode=Release spectral.lpi
```

The executable is written to `build/release/<os>-<cpu>/`. The program can
also be built from `src/spectral.lpi` in the Lazarus IDE.

Spectral looks for the SeaBreeze library in this order:

| | |
| --- | --- |
| Windows | `SeaBreeze.dll` next to the executable, then the usual DLL search path |
| Linux | `libseabreeze.so` next to the executable, then `../lib/spectral/`, then the system library path |
| macOS | `libseabreeze.dylib` next to the executable, then `../Frameworks/`, then the system library path |

The log shows which file was loaded. Without a library or a spectrometer,
`spectral --simulator` adds a simulated spectrometer.

## Packages

The `Makefile` builds the Linux and macOS packages. Unpack the SeaBreeze
release into `../seabreeze` (so that the library is in `../seabreeze/lib`), or
pass its folder with `SEABREEZE_DIR`:

```sh
make build_deb SEABREEZE_DIR=/path/to/seabreeze-3.1.0-linux-amd64   # Debian package
make build_dmg SEABREEZE_DIR=/path/to/seabreeze-3.1.0-macos-arm64   # macOS disk image
```

On Windows, copy `bin/SeaBreeze.dll` from the release to `windows/` and run
`makensis windows/Spectral.nsi`.

The GitHub workflow `.github/workflows/release.yml` does all of this when a
release is published: it downloads the SeaBreeze release given in
`SEABREEZE_VERSION` and attaches the installers to the Spectral release.
