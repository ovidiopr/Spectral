// Ocean Optics page: read-only view of the calibration data stored in the spectrometer
unit uSeaBreezeCalibrationPage;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, uSpectrometer, uSpectrometerPage,
  uSeaBreezeDriver;

type

  { TSeaBreezeCalibrationPage }

  TSeaBreezeCalibrationPage = class(TSpectrometerPage)
    memCalibration: TMemo;
  private
    procedure AddCoefficients(Lines: TStrings; const Title: String; const Coeffs: DoubleArray);
    procedure AddEEPROMSlots(Lines: TStrings; Dev: TSeaBreezeSpectrometer);
  protected
    procedure LoadValues; override;
  public
    class function PageCaption: String; override;
    class function Supports(ASpectrometer: TSpectrometer): Boolean; override;
  end;

implementation

{$R *.lfm}

const
  // Highest slot tried; reading stops earlier at the first slot the device rejects
  MaxEEPROMSlot = 31;

var
  DotFormat: TFormatSettings;

// Usual meaning of the Ocean Optics EEPROM slots
function SlotMeaning(Slot: Integer): String;
begin
  case Slot of
    0: Result := 'serial number';
    1..4: Result := Format('wavelength C%d', [Slot - 1]);
    5: Result := 'stray light';
    6..13: Result := Format('nonlinearity C%d', [Slot - 6]);
    14: Result := 'nonlinearity order';
    15: Result := 'optical bench';
    16: Result := 'configuration';
  else
    Result := '';
  end;
end;

// Printable ASCII is kept and any other byte is shown as \xNN
function EscapeSlot(const S: String): String;
var
  i: Integer;
begin
  Result := '';
  for i := 1 to Length(S) do
    if (S[i] >= ' ') and (S[i] <= '~') then
      Result := Result + S[i]
    else
      Result := Result + Format('\x%.2X', [Ord(S[i])]);
end;

{ TSeaBreezeCalibrationPage }

class function TSeaBreezeCalibrationPage.PageCaption: String;
begin
  Result := 'Calibration data';
end;

class function TSeaBreezeCalibrationPage.Supports(ASpectrometer: TSpectrometer): Boolean;
begin
  Result := (ASpectrometer is TSeaBreezeSpectrometer) and
    ([cpEEPROM, cpNonlinearity, cpStrayLight] * ASpectrometer.Capabilities <> []);
end;

procedure TSeaBreezeCalibrationPage.AddCoefficients(Lines: TStrings; const Title: String;
  const Coeffs: DoubleArray);
var
  i: Integer;
begin
  if Length(Coeffs) = 0 then
    Lines.Add(Title + ': not available')
  else
  begin
    Lines.Add(Format('%s (%d coefficients):', [Title, Length(Coeffs)]));
    for i := 0 to High(Coeffs) do
      Lines.Add(Format('  C%d = %s', [i, FloatToStrF(Coeffs[i], ffExponent, 10, 2, DotFormat)]));
  end;
  Lines.Add('');
end;

procedure TSeaBreezeCalibrationPage.AddEEPROMSlots(Lines: TStrings; Dev: TSeaBreezeSpectrometer);
var
  Slot: Integer;
  Value, Meaning: String;
begin
  Lines.Add('EEPROM slots:');
  for Slot := 0 to MaxEEPROMSlot do
  begin
    if not Dev.ReadEEPROMSlot(Slot, Value) then Break;
    Meaning := SlotMeaning(Slot);
    if Meaning <> '' then Meaning := ' (' + Meaning + ')';
    Lines.Add(Format('  %2d%s: "%s"', [Slot, Meaning, EscapeSlot(Value)]));
  end;
  Lines.Add('');
end;

// The irradiance calibration is not read: some models (e.g. USB2000) never answer that request
procedure TSeaBreezeCalibrationPage.LoadValues;
var
  Dev: TSeaBreezeSpectrometer;
  L: TStringList;
begin
  Dev := TSeaBreezeSpectrometer(Spectrometer);
  L := TStringList.Create;
  try
    if cpNonlinearity in Dev.Capabilities then
      AddCoefficients(L, 'Nonlinearity correction', Dev.ReadNonlinearityCoeffs);
    if cpStrayLight in Dev.Capabilities then
      AddCoefficients(L, 'Stray light correction', Dev.ReadStrayLightCoeffs);
    if cpEEPROM in Dev.Capabilities then
      AddEEPROMSlots(L, Dev);
    memCalibration.Lines.Assign(L);
  finally
    L.Free;
  end;
end;

initialization
  DotFormat := DefaultFormatSettings;
  DotFormat.DecimalSeparator := '.';
  DotFormat.ThousandSeparator := #0;

end.
