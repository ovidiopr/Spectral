# Icons

SVG sources of the image list `ImageList` (TExtSVGImageList) in `src/umain.lfm`.
The file prefix is the image index; menus, action lists and the measurement tabs draw them
at 16 px, the toolbars at 32 px (`ImagesWidth = 32`).

To change an icon, edit the file and use Replace in the image list editor (double click
`ImageList` in the main form). New icons go at the end so existing indexes stay valid.

Sources: `new` icons were drawn for Spectral (the spectroscopy ones follow the earlier Spectral
drawings); the others are copied from Digit and Fito so the applications share one style.
The other files in this folder are the earlier PNG/SVG images and the application icon.

| Index | File | Used by | Source |
|---|---|---|---|
| 0 | `00_new.svg` | NewAction | Digit `icons/00_new_plot.svg` |
| 1 | `01_open.svg` | OpenAction | Digit `icons/01_open.svg` |
| 2 | `02_save.svg` | SaveAction | Digit `icons/02_save.svg` |
| 3 | `03_save_as.svg` | SaveAsAction, SaveConfigureAction | Digit `icons/03_save_as.svg` |
| 4 | `04_start_save.svg` | StartSaveAction | new |
| 5 | `05_pause_save.svg` | PauseSaveAction | new |
| 6 | `06_stop_save.svg` | StopSaveAction | new |
| 7 | `07_snapshot.svg` | SnapshotAction | new |
| 8 | `08_configure.svg` | ConfigureAction | Digit `icons/11_preferences-system.svg` |
| 9 | `09_background.svg` | BackgroundAction | new |
| 10 | `10_reference.svg` | ReferenceAction | new |
| 11 | `11_scope.svg` | ScopeAction, Scope tabs | new |
| 12 | `12_scope_bgnd.svg` | ScopeBgndAction, Scope-background tabs | new |
| 13 | `13_absorbance.svg` | AbsorbanceAction, Absorbance tabs | new |
| 14 | `14_transmittance.svg` | TransmittanceAction, Transmittance tabs | new |
| 15 | `15_reflectance.svg` | ReflectanceAction, Reflectance tabs | new |
| 16 | `16_irradiance.svg` | IrradianceAction, Irradiance tabs | new |
| 17 | `17_raman.svg` | RamanAction, Raman tabs | new |
| 18 | `18_config_device.svg` | ConfigDeviceAction | new |
| 19 | `19_run_device.svg` | RunStopAction (stopped) | new |
| 20 | `20_stop_device.svg` | RunStopAction (running, set in code) | new |
| 21 | `21_copy.svg` | CopyAction | Digit `icons/10_copy.svg` |
| 22 | `22_cut.svg` | CutAction | Fito `icons/07_cut.svg` |
| 23 | `23_paste.svg` | PasteAction | Fito `icons/09_paste.svg` |
| 24 | `24_undo.svg` | UndoAction | Digit `icons/08_undo.svg` |
| 25 | `25_redo.svg` | RedoAction | Digit `icons/09_redo.svg` |
| 26 | `26_refresh_devices.svg` | RefreshDevicesAction | new |
| 27 | `27_about.svg` | HelpAboutAction | Digit `icons/28_about.svg` |
| 28 | `28_exit.svg` | ExitAction | Digit `icons/07_exit.svg` |
| 29 | `29_chart.svg` | (not used) | new |
| 30 | `30_left_axis.svg` | LeftAxisAction | new |
| 31 | `31_bottom_axis.svg` | BottomAxisAction | new |
| 32 | `32_numeric.svg` | NumericAction | new |
| 33 | `33_rescale_all.svg` | RescaleAllAction | Digit `icons/57_zoom-fit-best.svg` |
| 34 | `34_rescale_y.svg` | RescaleYAxisAction | new |
| 35 | `35_rescale_x.svg` | RescaleXAxisAction | new |
| 36 | `36_start_save_all.svg` | StartSaveAllAction | new |
| 37 | `37_stop_save_all.svg` | StopSaveAllAction | Fito `icons/13_stop.svg` |
| 38 | `38_clear_snapshots.svg` | ClearSnapshotsAction | new |
