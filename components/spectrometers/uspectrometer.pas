// Vendor-neutral spectrometer classes: acquisition thread, parameters and driver registry
unit uSpectrometer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, SyncObjs, Math;

type
  DoubleArray = array of Double;
  LongIntArray = array of LongInt;

  TSpectrometerMessageType = (smInfo, smWarning, smError);
  TSpectrometerMessageEvent = procedure(Level: TSpectrometerMessageType; const Msg: String) of object;

  TSpectrometerCapability = (cpHWAveraging, cpHWBoxcar, cpElectricDark, cpStrobeLamp,
    cpTriggerMode, cpThermoElectric, cpShutter, cpIrradianceCal, cpEEPROM,
    cpWavelengthCalWrite, cpNonlinearity, cpStrayLight, cpContinuousStrobe,
    cpAcquisitionDelay);
  TSpectrometerCapabilities = set of TSpectrometerCapability;

  TSpectrometerDriver = class;
  TSpectrometer = class;

  TSpectrometerThread = class(TThread)
  private
    FOwner: TSpectrometer;
  protected
    procedure Execute; override;
  public
    constructor Create(AOwner: TSpectrometer);
    function IsTerminated: Boolean;
  end;

  TSpectrometer = class(TObject)
  private
    FDriver: TSpectrometerDriver;
    FThread: TSpectrometerThread;
    FIOLock, FParamsLock, FBufferLock, FMsgLock: TCriticalSection;
    FPendingMessages: TStringList;
    FLastThreadError: String;

    FAcquiring: Boolean;
    FNewDataAvailable: Boolean;
    FLatestSpectrum: DoubleArray;

    FParamsDirty: Boolean;
    FIntegrationTime, FPendIntegrationTime: DWord;
    FScansToAverage, FPendScansToAverage: Word;
    FBoxcarWidth, FPendBoxcarWidth: Byte;
    FStrobeLampEnabled, FPendStrobeLamp: Boolean;
    FElectricDarkEnabled, FPendElectricDark: Boolean;
    FTriggerMode: Integer;
    FHWAveraging, FHWBoxcar: Boolean;

    FOnParametersChanged: TNotifyEvent;

    function GetAcquiring: Boolean;
    function GetIntegrationTime: DWord;
    function GetScansToAverage: Word;
    function GetBoxcarWidth: Byte;
    function GetStrobeLampEnabled: Boolean;
    function GetElectricDarkEnabled: Boolean;
    function GetSpectrum: DoubleArray;
    function GetWavelengths: DoubleArray;
    procedure SetIntegrationTime(Value: DWord);
    procedure SetScansToAverage(Value: Word);
    procedure SetBoxcarWidth(Value: Byte);
    procedure SetStrobeLampEnabled(Value: Boolean);
    procedure SetElectricDarkEnabled(Value: Boolean);
    procedure SetTriggerMode(Value: Integer);

    procedure ParameterRequested;
    procedure ApplyPendingParameters;
    procedure AcquireOnce;
    procedure FlushMessages;
    procedure NotifyParametersChanged;
    procedure QueuedParametersChanged;
  protected
    // Filled by the driver before Activate
    FDeviceName: String;
    FSerialNumber: String;
    FHardwareRevision: String;
    FFirmwareRevision: String;
    FCapabilities: TSpectrometerCapabilities;
    FPixelCount: Integer;
    FWavelengths: DoubleArray;
    FDarkPixelIndices: LongIntArray;
    FMinIntegrationTime: DWord;
    FMaxIntegrationTime: DWord;
    FMaximumIntensity: Double;

    // Hardware primitives, always called with the I/O lock held
    function HWReadSpectrum(var Buffer: DoubleArray): Boolean; virtual; abstract;
    function HWSetIntegrationTime(Value: DWord): Boolean; virtual; abstract;
    function HWSetScansToAverage(Value: Word): Boolean; virtual;
    function HWSetBoxcarWidth(Value: Byte): Boolean; virtual;
    function HWSetStrobeLamp(Value: Boolean): Boolean; virtual;
    function HWSetTriggerMode(Value: Integer): Boolean; virtual;
    function GetWavelengthCoeffs: DoubleArray; virtual;

    procedure LockIO;
    procedure UnlockIO;
    procedure SetWavelengthData(const Values: DoubleArray);
    // Sends a message to the driver (main thread) or queues it (other threads)
    procedure PostMessage(Level: TSpectrometerMessageType; const Msg: String);
    // Reports an acquisition error only once until the next successful read
    procedure ReportThreadError(const Msg: String);
    // Applies the default parameters and starts the acquisition thread
    procedure Activate;
    // Stops the acquisition thread; drivers call it before releasing the hardware
    procedure Deactivate;
  public
    constructor Create(ADriver: TSpectrometerDriver); virtual;
    destructor Destroy; override;

    procedure StartAcquisition;
    procedure StopAcquisition;
    function HasNewData: Boolean;
    function WriteWavelengthCoeffs(const Coeffs: DoubleArray): Boolean; virtual;

    property Driver: TSpectrometerDriver read FDriver;
    property Capabilities: TSpectrometerCapabilities read FCapabilities;
    property DeviceName: String read FDeviceName;
    property SerialNumber: String read FSerialNumber;
    property HardwareRevision: String read FHardwareRevision;
    property FirmwareRevision: String read FFirmwareRevision;
    property PixelCount: Integer read FPixelCount;
    property Wavelengths: DoubleArray read GetWavelengths;
    property DarkPixelIndices: LongIntArray read FDarkPixelIndices;
    property MinimumIntegrationTime: DWord read FMinIntegrationTime;
    property MaximumIntegrationTime: DWord read FMaxIntegrationTime;
    property MaximumIntensity: Double read FMaximumIntensity;
    property Acquiring: Boolean read GetAcquiring;
    property Spectrum: DoubleArray read GetSpectrum;
    property WavelengthCoeffs: DoubleArray read GetWavelengthCoeffs;

    property IntegrationTime: DWord read GetIntegrationTime write SetIntegrationTime;
    property ScansToAverage: Word read GetScansToAverage write SetScansToAverage;
    property BoxcarWidth: Byte read GetBoxcarWidth write SetBoxcarWidth;
    property StrobeLampEnabled: Boolean read GetStrobeLampEnabled write SetStrobeLampEnabled;
    property ElectricDarkEnabled: Boolean read GetElectricDarkEnabled write SetElectricDarkEnabled;
    property TriggerMode: Integer read FTriggerMode write SetTriggerMode;

    // Always delivered in the main thread
    property OnParametersChanged: TNotifyEvent read FOnParametersChanged write FOnParametersChanged;
  end;

  TSpectrometerDriver = class(TObject)
  private
    FSpectrometers: TFPList;
    FOnMessage: TSpectrometerMessageEvent;
    function GetCount: Integer;
    function GetSpectrometer(Index: Integer): TSpectrometer;
  protected
    procedure AddSpectrometer(ASpectrometer: TSpectrometer);
    procedure ClearSpectrometers; virtual;
    procedure DoProbe; virtual; abstract;
  public
    constructor Create; virtual;
    destructor Destroy; override;

    class function DriverName: String; virtual; abstract;
    class function IsSimulator: Boolean; virtual;
    // True when the vendor library (if any) could be loaded
    function Available: Boolean; virtual;
    function LoadError: String; virtual;
    // Full path of the vendor library in use, empty when there is none
    function LibraryFile: String; virtual;
    procedure Refresh;
    procedure HardReset; virtual;
    procedure DoMessage(Level: TSpectrometerMessageType; const Msg: String);

    property Count: Integer read GetCount;
    property Spectrometers[Index: Integer]: TSpectrometer read GetSpectrometer; default;
    property OnMessage: TSpectrometerMessageEvent read FOnMessage write FOnMessage;
  end;

  TSpectrometerDriverClass = class of TSpectrometerDriver;

procedure RegisterSpectrometerDriver(AClass: TSpectrometerDriverClass);
function SpectrometerDriverCount: Integer;
function SpectrometerDriverClass(Index: Integer): TSpectrometerDriverClass;

// Centered moving average with a half-width of Width pixels
function ApplyBoxcar(const Input: DoubleArray; Width: Integer): DoubleArray;

implementation

var
  DriverClasses: array of TSpectrometerDriverClass;

procedure RegisterSpectrometerDriver(AClass: TSpectrometerDriverClass);
var
  i: Integer;
begin
  for i := 0 to High(DriverClasses) do
    if DriverClasses[i] = AClass then Exit;
  SetLength(DriverClasses, Length(DriverClasses) + 1);
  DriverClasses[High(DriverClasses)] := AClass;
end;

function SpectrometerDriverCount: Integer;
begin
  Result := Length(DriverClasses);
end;

function SpectrometerDriverClass(Index: Integer): TSpectrometerDriverClass;
begin
  Result := DriverClasses[Index];
end;

function ApplyBoxcar(const Input: DoubleArray; Width: Integer): DoubleArray;
var
  i, n, Lo, Hi: Integer;
  Sum: Double;
begin
  n := Length(Input);
  if (Width <= 0) or (n = 0) then Exit(Copy(Input));
  SetLength(Result, n);
  Sum := 0;
  for i := 0 to Min(Width, n - 1) do
    Sum := Sum + Input[i];
  for i := 0 to n - 1 do
  begin
    Lo := Max(0, i - Width);
    Hi := Min(n - 1, i + Width);
    Result[i] := Sum/(Hi - Lo + 1);
    if i - Width >= 0 then
      Sum := Sum - Input[i - Width];
    if i + Width + 1 < n then
      Sum := Sum + Input[i + Width + 1];
  end;
end;

function InMainThread: Boolean;
begin
  Result := GetCurrentThreadId = MainThreadID;
end;

{ TSpectrometerThread }

constructor TSpectrometerThread.Create(AOwner: TSpectrometer);
begin
  FOwner := AOwner;
  inherited Create(False);
end;

function TSpectrometerThread.IsTerminated: Boolean;
begin
  Result := Terminated;
end;

procedure TSpectrometerThread.Execute;
begin
  while not Terminated do
  begin
    if FOwner.Acquiring then
    begin
      try
        FOwner.AcquireOnce;
      except
        on E: Exception do
        begin
          FOwner.ReportThreadError(E.Message);
          Sleep(100);
        end;
      end;
    end
    else
      Sleep(50);
  end;
end;

{ TSpectrometer }

constructor TSpectrometer.Create(ADriver: TSpectrometerDriver);
begin
  inherited Create;
  FDriver := ADriver;
  FIOLock := TCriticalSection.Create;
  FParamsLock := TCriticalSection.Create;
  FBufferLock := TCriticalSection.Create;
  FMsgLock := TCriticalSection.Create;
  FPendingMessages := TStringList.Create;

  FIntegrationTime := 100000;
  FScansToAverage := 1;
  FBoxcarWidth := 0;
  FStrobeLampEnabled := False;
  FElectricDarkEnabled := False;
  FTriggerMode := 0;
  FPendIntegrationTime := FIntegrationTime;
  FPendScansToAverage := FScansToAverage;
  FPendBoxcarWidth := FBoxcarWidth;
  FPendStrobeLamp := FStrobeLampEnabled;
  FPendElectricDark := FElectricDarkEnabled;
end;

destructor TSpectrometer.Destroy;
begin
  Deactivate;
  // Drop events queued for this object that the main thread has not run yet
  TThread.RemoveQueuedEvents(@FlushMessages);
  TThread.RemoveQueuedEvents(@QueuedParametersChanged);
  FreeAndNil(FPendingMessages);
  FreeAndNil(FMsgLock);
  FreeAndNil(FBufferLock);
  FreeAndNil(FParamsLock);
  FreeAndNil(FIOLock);
  inherited Destroy;
end;

procedure TSpectrometer.Activate;
begin
  LockIO;
  try
    if FIntegrationTime < FMinIntegrationTime then
      FIntegrationTime := FMinIntegrationTime;
    if HWSetIntegrationTime(FIntegrationTime) then
      FPendIntegrationTime := FIntegrationTime;
    FHWAveraging := (cpHWAveraging in FCapabilities) and HWSetScansToAverage(FScansToAverage);
    FHWBoxcar := (cpHWBoxcar in FCapabilities) and HWSetBoxcarWidth(FBoxcarWidth);
    if cpStrobeLamp in FCapabilities then
      HWSetStrobeLamp(False);
    if cpTriggerMode in FCapabilities then
      HWSetTriggerMode(0);
  finally
    UnlockIO;
  end;
  FThread := TSpectrometerThread.Create(Self);
end;

procedure TSpectrometer.Deactivate;
begin
  StopAcquisition;
  if Assigned(FThread) then
  begin
    FThread.Terminate;
    FThread.WaitFor;
    FreeAndNil(FThread);
  end;
end;

procedure TSpectrometer.LockIO;
begin
  FIOLock.Enter;
end;

procedure TSpectrometer.UnlockIO;
begin
  FIOLock.Leave;
end;

procedure TSpectrometer.SetWavelengthData(const Values: DoubleArray);
begin
  FBufferLock.Enter;
  try
    FWavelengths := Copy(Values);
  finally
    FBufferLock.Leave;
  end;
end;

function TSpectrometer.HWSetScansToAverage(Value: Word): Boolean;
begin
  Result := False;
end;

function TSpectrometer.HWSetBoxcarWidth(Value: Byte): Boolean;
begin
  Result := False;
end;

function TSpectrometer.HWSetStrobeLamp(Value: Boolean): Boolean;
begin
  Result := False;
end;

function TSpectrometer.HWSetTriggerMode(Value: Integer): Boolean;
begin
  Result := False;
end;

function TSpectrometer.GetWavelengthCoeffs: DoubleArray;
begin
  Result := nil;
end;

function TSpectrometer.WriteWavelengthCoeffs(const Coeffs: DoubleArray): Boolean;
begin
  Result := False;
end;

procedure TSpectrometer.PostMessage(Level: TSpectrometerMessageType; const Msg: String);
begin
  if InMainThread then
  begin
    if Assigned(FDriver) then FDriver.DoMessage(Level, Msg);
    Exit;
  end;
  FMsgLock.Enter;
  try
    FPendingMessages.AddObject(Msg, TObject(PtrInt(Ord(Level))));
  finally
    FMsgLock.Leave;
  end;
  TThread.Queue(nil, @FlushMessages);
end;

procedure TSpectrometer.FlushMessages;
var
  Msgs: TStringList;
  i: Integer;
begin
  Msgs := TStringList.Create;
  try
    FMsgLock.Enter;
    try
      Msgs.Assign(FPendingMessages);
      FPendingMessages.Clear;
    finally
      FMsgLock.Leave;
    end;
    if Assigned(FDriver) then
      for i := 0 to Msgs.Count - 1 do
        FDriver.DoMessage(TSpectrometerMessageType(PtrInt(Msgs.Objects[i])), Msgs[i]);
  finally
    Msgs.Free;
  end;
end;

procedure TSpectrometer.ReportThreadError(const Msg: String);
begin
  if Msg = FLastThreadError then Exit;
  FLastThreadError := Msg;
  PostMessage(smError, Format('%s (%s): %s', [FDeviceName, FSerialNumber, Msg]));
end;

procedure TSpectrometer.NotifyParametersChanged;
begin
  if InMainThread then
  begin
    if Assigned(FOnParametersChanged) then FOnParametersChanged(Self);
  end
  else
    TThread.Queue(nil, @QueuedParametersChanged);
end;

procedure TSpectrometer.QueuedParametersChanged;
begin
  if Assigned(FOnParametersChanged) then FOnParametersChanged(Self);
end;

function TSpectrometer.GetAcquiring: Boolean;
begin
  FParamsLock.Enter;
  try
    Result := FAcquiring;
  finally
    FParamsLock.Leave;
  end;
end;

procedure TSpectrometer.StartAcquisition;
begin
  FParamsLock.Enter;
  try
    FAcquiring := True;
  finally
    FParamsLock.Leave;
  end;
end;

procedure TSpectrometer.StopAcquisition;
begin
  FParamsLock.Enter;
  try
    FAcquiring := False;
  finally
    FParamsLock.Leave;
  end;
end;

function TSpectrometer.HasNewData: Boolean;
begin
  FBufferLock.Enter;
  try
    Result := FNewDataAvailable;
  finally
    FBufferLock.Leave;
  end;
end;

function TSpectrometer.GetSpectrum: DoubleArray;
begin
  FBufferLock.Enter;
  try
    if Length(FLatestSpectrum) > 0 then
      Result := Copy(FLatestSpectrum)
    else
    begin
      Result := nil;
      SetLength(Result, FPixelCount);
    end;
    FNewDataAvailable := False;
  finally
    FBufferLock.Leave;
  end;
end;

function TSpectrometer.GetWavelengths: DoubleArray;
begin
  FBufferLock.Enter;
  try
    Result := Copy(FWavelengths);
  finally
    FBufferLock.Leave;
  end;
end;

function TSpectrometer.GetIntegrationTime: DWord;
begin
  FParamsLock.Enter;
  try
    Result := FIntegrationTime;
  finally
    FParamsLock.Leave;
  end;
end;

function TSpectrometer.GetScansToAverage: Word;
begin
  FParamsLock.Enter;
  try
    Result := FScansToAverage;
  finally
    FParamsLock.Leave;
  end;
end;

function TSpectrometer.GetBoxcarWidth: Byte;
begin
  FParamsLock.Enter;
  try
    Result := FBoxcarWidth;
  finally
    FParamsLock.Leave;
  end;
end;

function TSpectrometer.GetStrobeLampEnabled: Boolean;
begin
  FParamsLock.Enter;
  try
    Result := FStrobeLampEnabled;
  finally
    FParamsLock.Leave;
  end;
end;

function TSpectrometer.GetElectricDarkEnabled: Boolean;
begin
  FParamsLock.Enter;
  try
    Result := FElectricDarkEnabled;
  finally
    FParamsLock.Leave;
  end;
end;

procedure TSpectrometer.SetIntegrationTime(Value: DWord);
begin
  if Value < FMinIntegrationTime then
    Value := FMinIntegrationTime;
  if (FMaxIntegrationTime > 0) and (Value > FMaxIntegrationTime) then
    Value := FMaxIntegrationTime;
  FParamsLock.Enter;
  try
    if Value = FPendIntegrationTime then Exit;
    FPendIntegrationTime := Value;
    FParamsDirty := True;
  finally
    FParamsLock.Leave;
  end;
  ParameterRequested;
end;

procedure TSpectrometer.SetScansToAverage(Value: Word);
begin
  if Value < 1 then Value := 1;
  FParamsLock.Enter;
  try
    if Value = FPendScansToAverage then Exit;
    FPendScansToAverage := Value;
    FParamsDirty := True;
  finally
    FParamsLock.Leave;
  end;
  ParameterRequested;
end;

procedure TSpectrometer.SetBoxcarWidth(Value: Byte);
begin
  FParamsLock.Enter;
  try
    if Value = FPendBoxcarWidth then Exit;
    FPendBoxcarWidth := Value;
    FParamsDirty := True;
  finally
    FParamsLock.Leave;
  end;
  ParameterRequested;
end;

procedure TSpectrometer.SetStrobeLampEnabled(Value: Boolean);
begin
  if not (cpStrobeLamp in FCapabilities) then Value := False;
  FParamsLock.Enter;
  try
    if Value = FPendStrobeLamp then Exit;
    FPendStrobeLamp := Value;
    FParamsDirty := True;
  finally
    FParamsLock.Leave;
  end;
  ParameterRequested;
end;

procedure TSpectrometer.SetElectricDarkEnabled(Value: Boolean);
begin
  if Length(FDarkPixelIndices) = 0 then Value := False;
  FParamsLock.Enter;
  try
    if Value = FPendElectricDark then Exit;
    FPendElectricDark := Value;
    FParamsDirty := True;
  finally
    FParamsLock.Leave;
  end;
  ParameterRequested;
end;

procedure TSpectrometer.SetTriggerMode(Value: Integer);
var
  Ok: Boolean;
begin
  if not (cpTriggerMode in FCapabilities) then Exit;
  LockIO;
  try
    Ok := HWSetTriggerMode(Value);
  finally
    UnlockIO;
  end;
  if Ok then
    FTriggerMode := Value
  else
    PostMessage(smWarning, Format('%s: trigger mode %d not accepted', [FDeviceName, Value]));
end;

procedure TSpectrometer.ParameterRequested;
begin
  // While acquiring, the thread applies the change between two spectra
  if not Acquiring then ApplyPendingParameters;
end;

procedure TSpectrometer.ApplyPendingParameters;
var
  PIntTime: DWord;
  PScans: Word;
  PBoxcar: Byte;
  PStrobe, PDark, Changed, HWAvg, HWBox: Boolean;
begin
  FParamsLock.Enter;
  try
    if not FParamsDirty then Exit;
    FParamsDirty := False;
    PIntTime := FPendIntegrationTime;
    PScans := FPendScansToAverage;
    PBoxcar := FPendBoxcarWidth;
    PStrobe := FPendStrobeLamp;
    PDark := FPendElectricDark;
  finally
    FParamsLock.Leave;
  end;

  Changed := False;
  LockIO;
  try
    if PIntTime <> FIntegrationTime then
    begin
      if HWSetIntegrationTime(PIntTime) then
      begin
        FParamsLock.Enter;
        FIntegrationTime := PIntTime;
        FParamsLock.Leave;
        Changed := True;
      end
      else
        PostMessage(smError, Format('%s: integration time %d us not accepted', [FDeviceName, PIntTime]));
    end;

    if PScans <> FScansToAverage then
    begin
      HWAvg := (cpHWAveraging in FCapabilities) and HWSetScansToAverage(PScans);
      // Reset the hardware to single scans when switching to software averaging
      if FHWAveraging and not HWAvg then HWSetScansToAverage(1);
      FParamsLock.Enter;
      FScansToAverage := PScans;
      FHWAveraging := HWAvg;
      FParamsLock.Leave;
      Changed := True;
    end;

    if PBoxcar <> FBoxcarWidth then
    begin
      HWBox := (cpHWBoxcar in FCapabilities) and HWSetBoxcarWidth(PBoxcar);
      if FHWBoxcar and not HWBox then HWSetBoxcarWidth(0);
      FParamsLock.Enter;
      FBoxcarWidth := PBoxcar;
      FHWBoxcar := HWBox;
      FParamsLock.Leave;
      Changed := True;
    end;

    if PStrobe <> FStrobeLampEnabled then
    begin
      if HWSetStrobeLamp(PStrobe) then
      begin
        FParamsLock.Enter;
        FStrobeLampEnabled := PStrobe;
        FParamsLock.Leave;
        Changed := True;
      end;
    end;
  finally
    UnlockIO;
  end;

  if PDark <> FElectricDarkEnabled then
  begin
    FParamsLock.Enter;
    FElectricDarkEnabled := PDark;
    FParamsLock.Leave;
    Changed := True;
  end;

  // Keep the pending values equal to what the hardware accepted
  FParamsLock.Enter;
  try
    if not FParamsDirty then
    begin
      FPendIntegrationTime := FIntegrationTime;
      FPendStrobeLamp := FStrobeLampEnabled;
    end;
  finally
    FParamsLock.Leave;
  end;

  if Changed then NotifyParametersChanged;
end;

procedure TSpectrometer.AcquireOnce;
var
  i, j, Reads, Good, NDark: Integer;
  Raw, Acc: DoubleArray;
  Scans, Boxcar: Integer;
  HWAvg, HWBox, EDark, Ok: Boolean;
  DarkAvg: Double;
begin
  ApplyPendingParameters;

  FParamsLock.Enter;
  try
    Scans := Max(1, FScansToAverage);
    Boxcar := FBoxcarWidth;
    HWAvg := FHWAveraging;
    HWBox := FHWBoxcar;
    EDark := FElectricDarkEnabled;
  finally
    FParamsLock.Leave;
  end;

  if FPixelCount <= 0 then
  begin
    Sleep(100);
    Exit;
  end;
  if HWAvg then Reads := 1 else Reads := Scans;
  SetLength(Raw, FPixelCount);
  SetLength(Acc, FPixelCount);
  for j := 0 to FPixelCount - 1 do Acc[j] := 0;

  Good := 0;
  for i := 1 to Reads do
  begin
    if FThread.IsTerminated or (not Acquiring) then Exit;
    LockIO;
    try
      Ok := HWReadSpectrum(Raw);
    finally
      UnlockIO;
    end;
    if Ok then
    begin
      for j := 0 to FPixelCount - 1 do
        Acc[j] := Acc[j] + Raw[j];
      Inc(Good);
    end;
  end;

  if Good = 0 then
  begin
    // Avoid a busy loop while the device keeps failing
    Sleep(100);
    Exit;
  end;
  FLastThreadError := '';

  for j := 0 to FPixelCount - 1 do
    Acc[j] := Acc[j]/Good;

  if EDark and (Length(FDarkPixelIndices) > 0) then
  begin
    DarkAvg := 0;
    NDark := 0;
    for i := 0 to High(FDarkPixelIndices) do
      if (FDarkPixelIndices[i] >= 0) and (FDarkPixelIndices[i] < FPixelCount) then
      begin
        DarkAvg := DarkAvg + Acc[FDarkPixelIndices[i]];
        Inc(NDark);
      end;
    if NDark > 0 then
    begin
      DarkAvg := DarkAvg/NDark;
      for j := 0 to FPixelCount - 1 do
        Acc[j] := Acc[j] - DarkAvg;
    end;
  end;

  if (not HWBox) and (Boxcar > 0) then
    Acc := ApplyBoxcar(Acc, Boxcar);

  FBufferLock.Enter;
  try
    FLatestSpectrum := Acc;
    FNewDataAvailable := True;
  finally
    FBufferLock.Leave;
  end;
end;

{ TSpectrometerDriver }

constructor TSpectrometerDriver.Create;
begin
  inherited Create;
  FSpectrometers := TFPList.Create;
end;

destructor TSpectrometerDriver.Destroy;
begin
  ClearSpectrometers;
  FreeAndNil(FSpectrometers);
  inherited Destroy;
end;

class function TSpectrometerDriver.IsSimulator: Boolean;
begin
  Result := False;
end;

function TSpectrometerDriver.Available: Boolean;
begin
  Result := True;
end;

function TSpectrometerDriver.LoadError: String;
begin
  Result := '';
end;

function TSpectrometerDriver.LibraryFile: String;
begin
  Result := '';
end;

function TSpectrometerDriver.GetCount: Integer;
begin
  Result := FSpectrometers.Count;
end;

function TSpectrometerDriver.GetSpectrometer(Index: Integer): TSpectrometer;
begin
  if (Index >= 0) and (Index < FSpectrometers.Count) then
    Result := TSpectrometer(FSpectrometers[Index])
  else
    Result := nil;
end;

procedure TSpectrometerDriver.AddSpectrometer(ASpectrometer: TSpectrometer);
begin
  FSpectrometers.Add(ASpectrometer);
end;

procedure TSpectrometerDriver.ClearSpectrometers;
var
  i: Integer;
begin
  for i := FSpectrometers.Count - 1 downto 0 do
    TSpectrometer(FSpectrometers[i]).Free;
  FSpectrometers.Clear;
end;

procedure TSpectrometerDriver.Refresh;
begin
  ClearSpectrometers;
  if Available then
    DoProbe
  else
    DoMessage(smWarning, Format('%s driver not available: %s', [DriverName, LoadError]));
end;

procedure TSpectrometerDriver.HardReset;
begin
  Refresh;
end;

procedure TSpectrometerDriver.DoMessage(Level: TSpectrometerMessageType; const Msg: String);
begin
  if Assigned(FOnMessage) then FOnMessage(Level, Msg);
end;

end.
