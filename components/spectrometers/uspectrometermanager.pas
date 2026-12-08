// Non-visual component that owns the registered drivers and lists all their spectrometers
unit uSpectrometerManager;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uSpectrometer;

type
  TSpectrometerManager = class(TComponent)
  private
    FDrivers: TFPList;
    FSimulatorEnabled: Boolean;
    FOnMessage: TSpectrometerMessageEvent;
    FOnDevicesChanged: TNotifyEvent;
    function GetDriverCount: Integer;
    function GetDriver(Index: Integer): TSpectrometerDriver;
    function GetCount: Integer;
    function GetSpectrometer(Index: Integer): TSpectrometer;
    procedure SetSimulatorEnabled(Value: Boolean);
    procedure CreateDrivers;
    procedure FreeDrivers;
    procedure DriverMessage(Level: TSpectrometerMessageType; const Msg: String);
    procedure DoDevicesChanged;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    // Both free every spectrometer, so callers must drop their references first
    procedure Refresh;
    procedure HardReset;

    property DriverCount: Integer read GetDriverCount;
    property Drivers[Index: Integer]: TSpectrometerDriver read GetDriver;
    property Count: Integer read GetCount;
    property Spectrometers[Index: Integer]: TSpectrometer read GetSpectrometer; default;
  published
    property SimulatorEnabled: Boolean read FSimulatorEnabled write SetSimulatorEnabled default False;
    property OnMessage: TSpectrometerMessageEvent read FOnMessage write FOnMessage;
    property OnDevicesChanged: TNotifyEvent read FOnDevicesChanged write FOnDevicesChanged;
  end;

implementation

constructor TSpectrometerManager.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDrivers := TFPList.Create;
end;

destructor TSpectrometerManager.Destroy;
begin
  FreeDrivers;
  FreeAndNil(FDrivers);
  inherited Destroy;
end;

procedure TSpectrometerManager.CreateDrivers;
var
  i: Integer;
  DriverClass: TSpectrometerDriverClass;
  Driver: TSpectrometerDriver;
begin
  for i := 0 to SpectrometerDriverCount - 1 do
  begin
    DriverClass := SpectrometerDriverClass(i);
    if DriverClass.IsSimulator and not FSimulatorEnabled then Continue;
    Driver := DriverClass.Create;
    Driver.OnMessage := @DriverMessage;
    FDrivers.Add(Driver);
  end;
  if FDrivers.Count = 0 then
    DriverMessage(smWarning, 'No spectrometer drivers registered');
end;

procedure TSpectrometerManager.FreeDrivers;
var
  i: Integer;
begin
  if FDrivers = nil then Exit;
  for i := FDrivers.Count - 1 downto 0 do
    TSpectrometerDriver(FDrivers[i]).Free;
  FDrivers.Clear;
end;

procedure TSpectrometerManager.Refresh;
var
  i: Integer;
begin
  if csDesigning in ComponentState then Exit;
  if FDrivers.Count = 0 then CreateDrivers;
  for i := 0 to FDrivers.Count - 1 do
    TSpectrometerDriver(FDrivers[i]).Refresh;
  DoDevicesChanged;
end;

procedure TSpectrometerManager.HardReset;
var
  i: Integer;
begin
  if csDesigning in ComponentState then Exit;
  if FDrivers.Count = 0 then CreateDrivers;
  for i := 0 to FDrivers.Count - 1 do
    TSpectrometerDriver(FDrivers[i]).HardReset;
  DoDevicesChanged;
end;

procedure TSpectrometerManager.SetSimulatorEnabled(Value: Boolean);
begin
  if Value = FSimulatorEnabled then Exit;
  FSimulatorEnabled := Value;
  // The driver set is rebuilt on the next Refresh
  if FDrivers.Count > 0 then
  begin
    FreeDrivers;
    DoDevicesChanged;
  end;
end;

function TSpectrometerManager.GetDriverCount: Integer;
begin
  Result := FDrivers.Count;
end;

function TSpectrometerManager.GetDriver(Index: Integer): TSpectrometerDriver;
begin
  Result := TSpectrometerDriver(FDrivers[Index]);
end;

function TSpectrometerManager.GetCount: Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to FDrivers.Count - 1 do
    Inc(Result, TSpectrometerDriver(FDrivers[i]).Count);
end;

function TSpectrometerManager.GetSpectrometer(Index: Integer): TSpectrometer;
var
  i: Integer;
  Driver: TSpectrometerDriver;
begin
  Result := nil;
  if Index < 0 then Exit;
  for i := 0 to FDrivers.Count - 1 do
  begin
    Driver := TSpectrometerDriver(FDrivers[i]);
    if Index < Driver.Count then Exit(Driver.Spectrometers[Index]);
    Dec(Index, Driver.Count);
  end;
end;

procedure TSpectrometerManager.DriverMessage(Level: TSpectrometerMessageType; const Msg: String);
begin
  if Assigned(FOnMessage) then FOnMessage(Level, Msg);
end;

procedure TSpectrometerManager.DoDevicesChanged;
begin
  if Assigned(FOnDevicesChanged) then FOnDevicesChanged(Self);
end;

end.
