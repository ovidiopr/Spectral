// SeaBreeze driver for Ocean Optics spectrometers
unit uSeaBreezeDriver;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, ctypes, uSpectrometer, uSeaBreezeAPI;

type
  TCLongArray = array of clong;

  // Feature IDs of one spectrometer; -1 when the device lacks the feature
  TSeaBreezeFeatures = record
    Spectrometer: clong;
    SerialNumber: clong;
    Revision: clong;
    SpectrumProcessing: clong;
    ThermoElectric: clong;
    StrobeLamp: clong;
    PixelBinning: clong;
    EEPROM: clong;
    Shutter: clong;
    Nonlinearity: clong;
    StrayLight: clong;
    ContinuousStrobe: clong;
    IrradCal: clong;
    AcquisitionDelay: clong;
  end;

  TSeaBreezeSpectrometer = class(TSpectrometer)
  private
    FDeviceID: clong;
    FFeatures: TSeaBreezeFeatures;
    FTECEnabled: Boolean;
    FTECSetPoint: Double;
    function GetEEPROMSlot(Slot: Integer): String;
    function ReadCoefficients(FeatureID: clong; IsStrayLight: Boolean): DoubleArray;
  protected
    function HWReadSpectrum(var Buffer: DoubleArray): Boolean; override;
    function HWSetIntegrationTime(Value: DWord): Boolean; override;
    function HWSetScansToAverage(Value: Word): Boolean; override;
    function HWSetBoxcarWidth(Value: Byte): Boolean; override;
    function HWSetStrobeLamp(Value: Boolean): Boolean; override;
    function HWSetTriggerMode(Value: Integer): Boolean; override;
    function GetWavelengthCoeffs: DoubleArray; override;
  public
    constructor CreateDevice(ADriver: TSpectrometerDriver; ADeviceID: clong;
      const AFeatures: TSeaBreezeFeatures);

    function ReadEEPROMSlot(Slot: Integer; out Value: String): Boolean;
    function WriteEEPROMSlot(Slot: Integer; const Value: String): Boolean;
    function WriteWavelengthCoeffs(const Coeffs: DoubleArray): Boolean; override;
    function ReloadWavelengths: Boolean;
    function ReadNonlinearityCoeffs: DoubleArray;
    function ReadStrayLightCoeffs: DoubleArray;
    function ReadIrradianceCalibration: DoubleArray;
    function ReadTECTemperature(out Value: Double): Boolean;
    function SetTECSetPoint(Value: Double): Boolean;
    function SetTECEnabled(Value: Boolean): Boolean;
    function SetShutterOpen(Value: Boolean): Boolean;
    function SetContinuousStrobePeriod(Micros: DWord): Boolean;
    function SetContinuousStrobeEnabled(Value: Boolean): Boolean;
    function SetAcquisitionDelay(Micros: DWord): Boolean;

    property DeviceID: clong read FDeviceID;
    property Features: TSeaBreezeFeatures read FFeatures;
    property EEPROMSlot[Slot: Integer]: String read GetEEPROMSlot;
    // Last cooler state written by this program; the set point is NaN until one is written
    property TECEnabled: Boolean read FTECEnabled;
    property TECSetPoint: Double read FTECSetPoint;
  end;

  TSeaBreezeDriver = class(TSpectrometerDriver)
  private
    FInitialized: Boolean;
    FOpenDevices: TCLongArray;
    procedure CloseDevices;
  protected
    procedure ClearSpectrometers; override;
    procedure DoProbe; override;
  public
    destructor Destroy; override;
    class function DriverName: String; override;
    function Available: Boolean; override;
    function LoadError: String; override;
    function LibraryFile: String; override;
    procedure HardReset; override;
  end;

implementation

type
  TSBCountFunc = function(deviceID: clong; error_code: pcint): cint; cdecl;
  TSBIDsFunc = function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  // Same as TSBIDsFunc with an unsigned maximum (acquisition delay in SeaBreezeAPI.h)
  TSBIDsFuncU = function(deviceID: clong; error_code: pcint; features: pclong; max_features: cuint): cint; cdecl;

const
  // Ocean Optics EEPROM slots 1-4 hold the wavelength polynomial C0..C3
  WavelengthSlot0 = 1;
  EEPROMSlotSize = 16;

function DotFormat: TFormatSettings;
begin
  Result := DefaultFormatSettings;
  Result.DecimalSeparator := '.';
  Result.ThousandSeparator := #0;
end;

function DiscoverFeatures(DeviceID: clong; CountFunc: TSBCountFunc; IDsFunc: TSBIDsFunc): TCLongArray;
var
  Err, n: cint;
begin
  Result := nil;
  if not (Assigned(CountFunc) and Assigned(IDsFunc)) then Exit;
  Err := 0;
  n := CountFunc(DeviceID, @Err);
  if (Err <> SB_ERROR_SUCCESS) or (n <= 0) then Exit;
  SetLength(Result, n);
  n := IDsFunc(DeviceID, @Err, @Result[0], n);
  if (Err <> SB_ERROR_SUCCESS) or (n <= 0) then
    Result := nil
  else
    SetLength(Result, n);
end;

function DiscoverFeaturesU(DeviceID: clong; CountFunc: TSBCountFunc; IDsFunc: TSBIDsFuncU): TCLongArray;
var
  Err, n: cint;
begin
  Result := nil;
  if not (Assigned(CountFunc) and Assigned(IDsFunc)) then Exit;
  Err := 0;
  n := CountFunc(DeviceID, @Err);
  if (Err <> SB_ERROR_SUCCESS) or (n <= 0) then Exit;
  SetLength(Result, n);
  n := IDsFunc(DeviceID, @Err, @Result[0], n);
  if (Err <> SB_ERROR_SUCCESS) or (n <= 0) then
    Result := nil
  else
    SetLength(Result, n);
end;

function PickID(const IDs: TCLongArray; Index: Integer): clong;
begin
  if (Index >= 0) and (Index < Length(IDs)) then
    Result := IDs[Index]
  else
    Result := -1;
end;

{ TSeaBreezeSpectrometer }

constructor TSeaBreezeSpectrometer.CreateDevice(ADriver: TSpectrometerDriver;
  ADeviceID: clong; const AFeatures: TSeaBreezeFeatures);
var
  Err, n, i: cint;
  Buf: array[0..127] of AnsiChar;
  WL: DoubleArray;
  Idx: array of cint;
begin
  inherited Create(ADriver);
  FDeviceID := ADeviceID;
  FFeatures := AFeatures;
  FTECEnabled := False;
  FTECSetPoint := NaN;

  Err := 0;
  FillChar(Buf, SizeOf(Buf), 0);
  SB_get_device_type(FDeviceID, @Err, @Buf[0], SizeOf(Buf) - 1);
  if Err = SB_ERROR_SUCCESS then
    FDeviceName := String(PAnsiChar(@Buf[0]))
  else
    FDeviceName := 'Ocean Optics';

  FSerialNumber := '';
  if (FFeatures.SerialNumber >= 0) and Assigned(SB_get_serial_number) then
  begin
    FillChar(Buf, SizeOf(Buf), 0);
    SB_get_serial_number(FDeviceID, FFeatures.SerialNumber, @Err, @Buf[0], SizeOf(Buf) - 1);
    if Err = SB_ERROR_SUCCESS then
      FSerialNumber := Trim(String(PAnsiChar(@Buf[0])));
  end;

  FHardwareRevision := '';
  FFirmwareRevision := '';
  if (FFeatures.Revision >= 0) and Assigned(SB_revision_hardware_get) and Assigned(SB_revision_firmware_get) then
  begin
    n := SB_revision_hardware_get(FDeviceID, FFeatures.Revision, @Err);
    if Err = SB_ERROR_SUCCESS then FHardwareRevision := IntToHex(n, 2);
    n := SB_revision_firmware_get(FDeviceID, FFeatures.Revision, @Err);
    if Err = SB_ERROR_SUCCESS then FFirmwareRevision := IntToHex(n, 4);
  end;

  FPixelCount := SB_spectrometer_get_formatted_spectrum_length(FDeviceID, FFeatures.Spectrometer, @Err);
  if (Err <> SB_ERROR_SUCCESS) or (FPixelCount <= 0) then
    raise Exception.CreateFmt('%s: cannot read the number of pixels (%s)', [FDeviceName, SBErrorText(Err)]);

  // Wavelengths come from SeaBreeze, which applies each model's own calibration rules
  WL := nil;
  SetLength(WL, FPixelCount);
  n := SB_spectrometer_get_wavelengths(FDeviceID, FFeatures.Spectrometer, @Err, @WL[0], FPixelCount);
  if (Err <> SB_ERROR_SUCCESS) or (n <> FPixelCount) then
  begin
    PostMessage(smWarning, Format('%s: no wavelength calibration (%s), using pixel numbers', [FDeviceName, SBErrorText(Err)]));
    for i := 0 to FPixelCount - 1 do WL[i] := i;
  end;
  FWavelengths := WL;

  FDarkPixelIndices := nil;
  n := SB_spectrometer_get_electric_dark_pixel_count(FDeviceID, FFeatures.Spectrometer, @Err);
  if (Err = SB_ERROR_SUCCESS) and (n > 0) then
  begin
    Idx := nil;
    SetLength(Idx, n);
    n := SB_spectrometer_get_electric_dark_pixel_indices(FDeviceID, FFeatures.Spectrometer, @Err, @Idx[0], n);
    if (Err = SB_ERROR_SUCCESS) and (n > 0) then
    begin
      SetLength(FDarkPixelIndices, n);
      for i := 0 to n - 1 do FDarkPixelIndices[i] := Idx[i];
    end;
  end;

  FMinIntegrationTime := 1;
  n := SB_spectrometer_get_minimum_integration_time_micros(FDeviceID, FFeatures.Spectrometer, @Err);
  if (Err = SB_ERROR_SUCCESS) and (n > 0) then FMinIntegrationTime := n;
  FMaxIntegrationTime := 0;
  FMaximumIntensity := SB_spectrometer_get_maximum_intensity(FDeviceID, FFeatures.Spectrometer, @Err);
  if Err <> SB_ERROR_SUCCESS then FMaximumIntensity := 0;

  FCapabilities := [cpTriggerMode];
  if FFeatures.SpectrumProcessing >= 0 then FCapabilities := FCapabilities + [cpHWAveraging, cpHWBoxcar];
  if Length(FDarkPixelIndices) > 0 then Include(FCapabilities, cpElectricDark);
  if FFeatures.StrobeLamp >= 0 then Include(FCapabilities, cpStrobeLamp);
  if FFeatures.ThermoElectric >= 0 then Include(FCapabilities, cpThermoElectric);
  if FFeatures.Shutter >= 0 then Include(FCapabilities, cpShutter);
  if FFeatures.IrradCal >= 0 then Include(FCapabilities, cpIrradianceCal);
  if FFeatures.Nonlinearity >= 0 then Include(FCapabilities, cpNonlinearity);
  if FFeatures.StrayLight >= 0 then Include(FCapabilities, cpStrayLight);
  if FFeatures.ContinuousStrobe >= 0 then Include(FCapabilities, cpContinuousStrobe);
  if FFeatures.AcquisitionDelay >= 0 then Include(FCapabilities, cpAcquisitionDelay);
  if FFeatures.EEPROM >= 0 then
  begin
    Include(FCapabilities, cpEEPROM);
    if Assigned(SB_eeprom_write_slot) then Include(FCapabilities, cpWavelengthCalWrite);
  end;

  Activate;
end;

function TSeaBreezeSpectrometer.HWReadSpectrum(var Buffer: DoubleArray): Boolean;
var
  Err, n: cint;
begin
  Err := 0;
  n := SB_spectrometer_get_formatted_spectrum(FDeviceID, FFeatures.Spectrometer, @Err, @Buffer[0], Length(Buffer));
  Result := (Err = SB_ERROR_SUCCESS) and (n > 0);
  if not Result then
    ReportThreadError('cannot read spectrum (' + SBErrorText(Err) + ')');
end;

function TSeaBreezeSpectrometer.HWSetIntegrationTime(Value: DWord): Boolean;
var
  Err: cint;
begin
  Err := 0;
  SB_spectrometer_set_integration_time_micros(FDeviceID, FFeatures.Spectrometer, @Err, Value);
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.HWSetScansToAverage(Value: Word): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.SpectrumProcessing < 0) or not Assigned(SB_spectrum_processing_scans_to_average_set) then Exit;
  Err := 0;
  SB_spectrum_processing_scans_to_average_set(FDeviceID, FFeatures.SpectrumProcessing, @Err, Value);
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.HWSetBoxcarWidth(Value: Byte): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.SpectrumProcessing < 0) or not Assigned(SB_spectrum_processing_boxcar_width_set) then Exit;
  Err := 0;
  SB_spectrum_processing_boxcar_width_set(FDeviceID, FFeatures.SpectrumProcessing, @Err, Value);
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.HWSetStrobeLamp(Value: Boolean): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.StrobeLamp < 0) or not Assigned(SB_lamp_set_lamp_enable) then Exit;
  Err := 0;
  SB_lamp_set_lamp_enable(FDeviceID, FFeatures.StrobeLamp, @Err, Ord(Value));
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.HWSetTriggerMode(Value: Integer): Boolean;
var
  Err: cint;
begin
  Err := 0;
  SB_spectrometer_set_trigger_mode(FDeviceID, FFeatures.Spectrometer, @Err, Value);
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.ReadEEPROMSlot(Slot: Integer; out Value: String): Boolean;
var
  Err, n, i: cint;
  Buf: array[0..63] of cuchar;
begin
  Value := '';
  Result := False;
  if (FFeatures.EEPROM < 0) or not Assigned(SB_eeprom_read_slot) then Exit;
  FillChar(Buf, SizeOf(Buf), 0);
  Err := 0;
  LockIO;
  try
    n := SB_eeprom_read_slot(FDeviceID, FFeatures.EEPROM, @Err, Slot, @Buf[0], Length(Buf));
  finally
    UnlockIO;
  end;
  if Err <> SB_ERROR_SUCCESS then Exit;
  for i := 0 to Min(n, Length(Buf)) - 1 do
  begin
    if Buf[i] = 0 then Break;
    Value := Value + AnsiChar(Buf[i]);
  end;
  Value := Trim(Value);
  Result := True;
end;

function TSeaBreezeSpectrometer.WriteEEPROMSlot(Slot: Integer; const Value: String): Boolean;
var
  Err: cint;
  Buf: array[0..EEPROMSlotSize - 1] of cuchar;
  S: AnsiString;
  i: Integer;
begin
  Result := False;
  if (FFeatures.EEPROM < 0) or not Assigned(SB_eeprom_write_slot) then Exit;
  S := AnsiString(Value);
  if Length(S) > EEPROMSlotSize - 1 then
  begin
    PostMessage(smError, Format('%s: value "%s" does not fit in EEPROM slot %d', [FDeviceName, Value, Slot]));
    Exit;
  end;
  FillChar(Buf, SizeOf(Buf), 0);
  for i := 1 to Length(S) do Buf[i - 1] := Ord(S[i]);
  Err := 0;
  LockIO;
  try
    SB_eeprom_write_slot(FDeviceID, FFeatures.EEPROM, @Err, Slot, @Buf[0], Length(Buf));
  finally
    UnlockIO;
  end;
  Result := Err = SB_ERROR_SUCCESS;
  if not Result then
    PostMessage(smError, Format('%s: cannot write EEPROM slot %d (%s)', [FDeviceName, Slot, SBErrorText(Err)]));
end;

function TSeaBreezeSpectrometer.GetEEPROMSlot(Slot: Integer): String;
begin
  if not ReadEEPROMSlot(Slot, Result) then Result := '';
end;

function TSeaBreezeSpectrometer.GetWavelengthCoeffs: DoubleArray;
var
  i: Integer;
  S: String;
begin
  Result := nil;
  if FFeatures.EEPROM < 0 then Exit;
  SetLength(Result, 4);
  for i := 0 to 3 do
    if ReadEEPROMSlot(WavelengthSlot0 + i, S) then
      Result[i] := StrToFloatDef(S, 0.0, DotFormat)
    else
      Result[i] := 0.0;
end;

function TSeaBreezeSpectrometer.WriteWavelengthCoeffs(const Coeffs: DoubleArray): Boolean;
var
  i: Integer;
begin
  Result := False;
  if not (cpWavelengthCalWrite in FCapabilities) or (Length(Coeffs) < 4) then Exit;
  for i := 0 to 3 do
    if not WriteEEPROMSlot(WavelengthSlot0 + i, FloatToStrF(Coeffs[i], ffExponent, 8, 2, DotFormat)) then Exit;
  Result := ReloadWavelengths;
end;

function TSeaBreezeSpectrometer.ReloadWavelengths: Boolean;
var
  Err, n: cint;
  WL: DoubleArray;
begin
  WL := nil;
  SetLength(WL, FPixelCount);
  Err := 0;
  LockIO;
  try
    n := SB_spectrometer_get_wavelengths(FDeviceID, FFeatures.Spectrometer, @Err, @WL[0], FPixelCount);
  finally
    UnlockIO;
  end;
  Result := (Err = SB_ERROR_SUCCESS) and (n = FPixelCount);
  if Result then SetWavelengthData(WL);
end;

function TSeaBreezeSpectrometer.ReadCoefficients(FeatureID: clong; IsStrayLight: Boolean): DoubleArray;
var
  Err, n: cint;
  Buf: array[0..31] of cdouble;
  i: Integer;
begin
  Result := nil;
  if FeatureID < 0 then Exit;
  Err := 0;
  n := 0;
  LockIO;
  try
    if IsStrayLight then
    begin
      if Assigned(SB_stray_light_coeffs_get) then
        n := SB_stray_light_coeffs_get(FDeviceID, FeatureID, @Err, @Buf[0], Length(Buf));
    end
    else if Assigned(SB_nonlinearity_coeffs_get) then
      n := SB_nonlinearity_coeffs_get(FDeviceID, FeatureID, @Err, @Buf[0], Length(Buf));
  finally
    UnlockIO;
  end;
  if (Err <> SB_ERROR_SUCCESS) or (n <= 0) then Exit;
  SetLength(Result, n);
  for i := 0 to n - 1 do Result[i] := Buf[i];
end;

function TSeaBreezeSpectrometer.ReadNonlinearityCoeffs: DoubleArray;
begin
  Result := ReadCoefficients(FFeatures.Nonlinearity, False);
end;

function TSeaBreezeSpectrometer.ReadStrayLightCoeffs: DoubleArray;
begin
  Result := ReadCoefficients(FFeatures.StrayLight, True);
end;

function TSeaBreezeSpectrometer.ReadIrradianceCalibration: DoubleArray;
var
  Err, n: cint;
  Buf: array of cfloat;
  i: Integer;
begin
  Result := nil;
  if (FFeatures.IrradCal < 0) or not Assigned(SB_irrad_calibration_read) then Exit;
  Buf := nil;
  SetLength(Buf, FPixelCount);
  Err := 0;
  LockIO;
  try
    n := SB_irrad_calibration_read(FDeviceID, FFeatures.IrradCal, @Err, @Buf[0], FPixelCount);
  finally
    UnlockIO;
  end;
  if (Err <> SB_ERROR_SUCCESS) or (n <= 0) then Exit;
  SetLength(Result, n);
  for i := 0 to n - 1 do Result[i] := Buf[i];
end;

function TSeaBreezeSpectrometer.ReadTECTemperature(out Value: Double): Boolean;
var
  Err: cint;
begin
  Value := 0;
  Result := False;
  if (FFeatures.ThermoElectric < 0) or not Assigned(SB_tec_read_temperature_degrees_C) then Exit;
  Err := 0;
  LockIO;
  try
    Value := SB_tec_read_temperature_degrees_C(FDeviceID, FFeatures.ThermoElectric, @Err);
  finally
    UnlockIO;
  end;
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.SetTECSetPoint(Value: Double): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.ThermoElectric < 0) or not Assigned(SB_tec_set_temperature_setpoint_degrees_C) then Exit;
  Err := 0;
  LockIO;
  try
    SB_tec_set_temperature_setpoint_degrees_C(FDeviceID, FFeatures.ThermoElectric, @Err, Value);
  finally
    UnlockIO;
  end;
  Result := Err = SB_ERROR_SUCCESS;
  if Result then FTECSetPoint := Value;
end;

function TSeaBreezeSpectrometer.SetTECEnabled(Value: Boolean): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.ThermoElectric < 0) or not Assigned(SB_tec_set_enable) then Exit;
  Err := 0;
  LockIO;
  try
    SB_tec_set_enable(FDeviceID, FFeatures.ThermoElectric, @Err, Ord(Value));
  finally
    UnlockIO;
  end;
  Result := Err = SB_ERROR_SUCCESS;
  if Result then FTECEnabled := Value;
end;

function TSeaBreezeSpectrometer.SetShutterOpen(Value: Boolean): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.Shutter < 0) or not Assigned(SB_shutter_set_shutter_open) then Exit;
  Err := 0;
  LockIO;
  try
    SB_shutter_set_shutter_open(FDeviceID, FFeatures.Shutter, @Err, Ord(Value));
  finally
    UnlockIO;
  end;
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.SetContinuousStrobePeriod(Micros: DWord): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.ContinuousStrobe < 0) or not Assigned(SB_continuous_strobe_set_continuous_strobe_period_micros) then Exit;
  Err := 0;
  LockIO;
  try
    SB_continuous_strobe_set_continuous_strobe_period_micros(FDeviceID, FFeatures.ContinuousStrobe, @Err, Micros);
  finally
    UnlockIO;
  end;
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.SetContinuousStrobeEnabled(Value: Boolean): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.ContinuousStrobe < 0) or not Assigned(SB_continuous_strobe_set_continuous_strobe_enable) then Exit;
  Err := 0;
  LockIO;
  try
    SB_continuous_strobe_set_continuous_strobe_enable(FDeviceID, FFeatures.ContinuousStrobe, @Err, Ord(Value));
  finally
    UnlockIO;
  end;
  Result := Err = SB_ERROR_SUCCESS;
end;

function TSeaBreezeSpectrometer.SetAcquisitionDelay(Micros: DWord): Boolean;
var
  Err: cint;
begin
  Result := False;
  if (FFeatures.AcquisitionDelay < 0) or not Assigned(SB_acquisition_delay_set_delay_microseconds) then Exit;
  Err := 0;
  LockIO;
  try
    SB_acquisition_delay_set_delay_microseconds(FDeviceID, FFeatures.AcquisitionDelay, @Err, Micros);
  finally
    UnlockIO;
  end;
  Result := Err = SB_ERROR_SUCCESS;
end;

{ TSeaBreezeDriver }

destructor TSeaBreezeDriver.Destroy;
begin
  ClearSpectrometers;
  if FInitialized and SeaBreezeLoaded then SB_shutdown();
  FInitialized := False;
  inherited Destroy;
end;

class function TSeaBreezeDriver.DriverName: String;
begin
  Result := 'SeaBreeze';
end;

function TSeaBreezeDriver.Available: Boolean;
begin
  Result := LoadSeaBreeze;
end;

function TSeaBreezeDriver.LoadError: String;
begin
  Result := SeaBreezeLoadError;
end;

function TSeaBreezeDriver.LibraryFile: String;
begin
  Result := SeaBreezeLibraryFile;
end;

procedure TSeaBreezeDriver.CloseDevices;
var
  i: Integer;
  Err: cint;
begin
  if SeaBreezeLoaded then
    for i := 0 to High(FOpenDevices) do
    begin
      Err := 0;
      SB_close_device(FOpenDevices[i], @Err);
    end;
  FOpenDevices := nil;
end;

procedure TSeaBreezeDriver.ClearSpectrometers;
begin
  // Spectrometers stop their threads before their device is closed
  inherited ClearSpectrometers;
  CloseDevices;
end;

procedure TSeaBreezeDriver.HardReset;
begin
  ClearSpectrometers;
  if FInitialized and SeaBreezeLoaded then SB_shutdown();
  FInitialized := False;
  Refresh;
end;

procedure TSeaBreezeDriver.DoProbe;
var
  i, k: Integer;
  n, Err: cint;
  IDs, SptIDs, SNIDs, RevIDs, ProcIDs, TECIDs, LampIDs, BinIDs, EEPROMIDs,
    ShutterIDs, NonLinIDs, StrayIDs, ContStrobeIDs, IrradIDs, DelayIDs: TCLongArray;
  F: TSeaBreezeFeatures;
  Spt: TSeaBreezeSpectrometer;
begin
  if not FInitialized then
  begin
    SB_initialize();
    FInitialized := True;
    // Show which copy of the library is in use, also when no device is connected
    if ExtractFilePath(SeaBreezeLibraryFile) = '' then
      DoMessage(smInfo, 'SeaBreeze: using ' + SeaBreezeLibraryFile + ' from the system library path')
    else
      DoMessage(smInfo, 'SeaBreeze: using ' + SeaBreezeLibraryFile);
  end;

  n := SB_probe_devices();
  if n <= 0 then
  begin
    DoMessage(smInfo, 'SeaBreeze: no devices found');
    Exit;
  end;
  IDs := nil;
  SetLength(IDs, n);
  n := SB_get_device_ids(@IDs[0], n);
  DoMessage(smInfo, Format('SeaBreeze: %d device(s) found', [n]));

  for i := 0 to n - 1 do
  begin
    Err := 0;
    if (SB_open_device(IDs[i], @Err) <> 0) or (Err <> SB_ERROR_SUCCESS) then
    begin
      DoMessage(smError, Format('SeaBreeze: cannot open device %d (%s)', [IDs[i], SBErrorText(Err)]));
      Continue;
    end;
    SetLength(FOpenDevices, Length(FOpenDevices) + 1);
    FOpenDevices[High(FOpenDevices)] := IDs[i];

    SptIDs := DiscoverFeatures(IDs[i], SB_get_number_of_spectrometer_features, SB_get_spectrometer_features);
    if Length(SptIDs) = 0 then
    begin
      DoMessage(smWarning, Format('SeaBreeze: device %d has no spectrometer feature', [IDs[i]]));
      Continue;
    end;
    SNIDs := DiscoverFeatures(IDs[i], SB_get_number_of_serial_number_features, SB_get_serial_number_features);
    RevIDs := DiscoverFeatures(IDs[i], SB_get_number_of_revision_features, SB_get_revision_features);
    ProcIDs := DiscoverFeatures(IDs[i], SB_get_number_of_spectrum_processing_features, SB_get_spectrum_processing_features);
    TECIDs := DiscoverFeatures(IDs[i], SB_get_number_of_thermo_electric_features, SB_get_thermo_electric_features);
    LampIDs := DiscoverFeatures(IDs[i], SB_get_number_of_lamp_features, SB_get_lamp_features);
    BinIDs := DiscoverFeatures(IDs[i], SB_get_number_of_pixel_binning_features, SB_get_pixel_binning_features);
    EEPROMIDs := DiscoverFeatures(IDs[i], SB_get_number_of_eeprom_features, SB_get_eeprom_features);
    ShutterIDs := DiscoverFeatures(IDs[i], SB_get_number_of_shutter_features, SB_get_shutter_features);
    NonLinIDs := DiscoverFeatures(IDs[i], SB_get_number_of_nonlinearity_coeffs_features, SB_get_nonlinearity_coeffs_features);
    StrayIDs := DiscoverFeatures(IDs[i], SB_get_number_of_stray_light_coeffs_features, SB_get_stray_light_coeffs_features);
    ContStrobeIDs := DiscoverFeatures(IDs[i], SB_get_number_of_continuous_strobe_features, SB_get_continuous_strobe_features);
    IrradIDs := DiscoverFeatures(IDs[i], SB_get_number_of_irrad_cal_features, SB_get_irrad_cal_features);
    DelayIDs := DiscoverFeaturesU(IDs[i], SB_get_number_of_acquisition_delay_features, SB_get_acquisition_delay_features);

    for k := 0 to High(SptIDs) do
    begin
      F.Spectrometer := SptIDs[k];
      F.SerialNumber := PickID(SNIDs, k);
      F.Revision := PickID(RevIDs, k);
      F.SpectrumProcessing := PickID(ProcIDs, k);
      F.ThermoElectric := PickID(TECIDs, k);
      F.StrobeLamp := PickID(LampIDs, k);
      F.PixelBinning := PickID(BinIDs, k);
      F.EEPROM := PickID(EEPROMIDs, k);
      F.Shutter := PickID(ShutterIDs, k);
      F.Nonlinearity := PickID(NonLinIDs, k);
      F.StrayLight := PickID(StrayIDs, k);
      F.ContinuousStrobe := PickID(ContStrobeIDs, k);
      F.IrradCal := PickID(IrradIDs, k);
      F.AcquisitionDelay := PickID(DelayIDs, k);
      try
        Spt := TSeaBreezeSpectrometer.CreateDevice(Self, IDs[i], F);
        AddSpectrometer(Spt);
        DoMessage(smInfo, Format('SeaBreeze: %s ready (S/N %s, %d pixels)', [Spt.DeviceName, Spt.SerialNumber, Spt.PixelCount]));
      except
        on E: Exception do
          DoMessage(smError, 'SeaBreeze: ' + E.Message);
      end;
    end;
  end;
end;

initialization
  RegisterSpectrometerDriver(TSeaBreezeDriver);

end.
