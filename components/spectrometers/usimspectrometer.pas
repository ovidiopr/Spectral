// Simulated spectrometer driver for testing without hardware and as a template for new vendors
unit uSimSpectrometer;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, uSpectrometer;

type
  TSimulatedSpectrometer = class(TSpectrometer)
  private
    FSeed: LongWord;
    FHWIntegrationTime: DWord;
    FLampOn: Boolean;
    function NextRandom: Double;
    function Gaussian: Double;
  protected
    function HWReadSpectrum(var Buffer: DoubleArray): Boolean; override;
    function HWSetIntegrationTime(Value: DWord): Boolean; override;
    function HWSetStrobeLamp(Value: Boolean): Boolean; override;
    function HWSetTriggerMode(Value: Integer): Boolean; override;
  public
    constructor CreateSimulated(ADriver: TSpectrometerDriver; AIndex: Integer);
  end;

  TSimulatedDriver = class(TSpectrometerDriver)
  protected
    procedure DoProbe; override;
  public
    class function DriverName: String; override;
    class function IsSimulator: Boolean; override;
  end;

implementation

const
  SimPixels = 2048;
  SimDarkPixels = 10;
  SimLambdaMin = 200.0;
  SimLambdaMax = 1100.0;
  SimDarkLevel = 1000.0;
  SimSaturation = 65535.0;
  // Hg-Ar lines (nm) and their relative intensities at 100 ms
  SimLines: array[0..5] of Double = (404.66, 435.83, 546.07, 696.54, 763.51, 811.53);
  SimHeights: array[0..5] of Double = (6000, 15000, 30000, 8000, 20000, 12000);
  SimLineWidth = 0.8;

{ TSimulatedSpectrometer }

constructor TSimulatedSpectrometer.CreateSimulated(ADriver: TSpectrometerDriver; AIndex: Integer);
var
  i: Integer;
begin
  inherited Create(ADriver);
  FSeed := 12345 + LongWord(AIndex)*7919;
  FDeviceName := 'Simulated spectrometer';
  FSerialNumber := Format('SIM%.4d', [AIndex + 1]);
  FHardwareRevision := '00';
  FFirmwareRevision := '0000';
  FPixelCount := SimPixels;
  SetLength(FWavelengths, SimPixels);
  for i := 0 to SimPixels - 1 do
    FWavelengths[i] := SimLambdaMin + (SimLambdaMax - SimLambdaMin)*i/(SimPixels - 1);
  SetLength(FDarkPixelIndices, SimDarkPixels);
  for i := 0 to SimDarkPixels - 1 do
    FDarkPixelIndices[i] := i;
  FMinIntegrationTime := 1000;
  FMaxIntegrationTime := 60000000;
  FMaximumIntensity := SimSaturation;
  FCapabilities := [cpElectricDark, cpStrobeLamp, cpTriggerMode];
  Activate;
end;

function TSimulatedSpectrometer.NextRandom: Double;
begin
  // xorshift32, one generator per device so threads do not share state
  FSeed := FSeed xor (FSeed shl 13);
  FSeed := FSeed xor (FSeed shr 17);
  FSeed := FSeed xor (FSeed shl 5);
  Result := (FSeed and $FFFFFF)/$1000000;
end;

function TSimulatedSpectrometer.Gaussian: Double;
var
  u1, u2: Double;
begin
  u1 := Max(NextRandom, 1e-12);
  u2 := NextRandom;
  Result := Sqrt(-2*Ln(u1))*Cos(2*Pi*u2);
end;

function TSimulatedSpectrometer.HWReadSpectrum(var Buffer: DoubleArray): Boolean;
var
  i, k: Integer;
  Scale, Lambda, Signal: Double;
begin
  // Emulate the exposure time of a real detector
  if FHWIntegrationTime >= 1000 then
    Sleep(FHWIntegrationTime div 1000)
  else
    Sleep(1);
  Scale := FHWIntegrationTime/100000;
  for i := 0 to High(Buffer) do
  begin
    Lambda := FWavelengths[i];
    Signal := 0;
    if i >= SimDarkPixels then
    begin
      for k := 0 to High(SimLines) do
        Signal := Signal + SimHeights[k]*Exp(-0.5*Sqr((Lambda - SimLines[k])/SimLineWidth));
      if FLampOn then
        Signal := Signal + 5000*Exp(-0.5*Sqr((Lambda - 600)/150));
      Signal := Signal*Scale;
    end;
    Signal := SimDarkLevel + Signal + Sqrt(Signal + 100)*Gaussian;
    Buffer[i] := EnsureRange(Signal, 0, SimSaturation);
  end;
  Result := True;
end;

function TSimulatedSpectrometer.HWSetIntegrationTime(Value: DWord): Boolean;
begin
  FHWIntegrationTime := Value;
  Result := True;
end;

function TSimulatedSpectrometer.HWSetStrobeLamp(Value: Boolean): Boolean;
begin
  FLampOn := Value;
  Result := True;
end;

function TSimulatedSpectrometer.HWSetTriggerMode(Value: Integer): Boolean;
begin
  Result := Value = 0;
end;

{ TSimulatedDriver }

class function TSimulatedDriver.DriverName: String;
begin
  Result := 'Simulator';
end;

class function TSimulatedDriver.IsSimulator: Boolean;
begin
  Result := True;
end;

procedure TSimulatedDriver.DoProbe;
begin
  AddSpectrometer(TSimulatedSpectrometer.CreateSimulated(Self, 0));
  DoMessage(smInfo, 'Simulator: 1 simulated spectrometer ready');
end;

initialization
  RegisterSpectrometerDriver(TSimulatedDriver);

end.
