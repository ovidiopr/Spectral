// Ocean Optics page: read-only view of the calibration data stored in the spectrometer
unit uSeaBreezeCalibrationPage;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, StdCtrls, uSpectrometer, uSpectrometerPage,
  uSeaBreezeDriver;

type

  { TSeaBreezeCalibrationPage }

  TSeaBreezeCalibrationPage = class(TSpectrometerPage)
    memCalibration: TMemo;
  private
    procedure AddCoefficients(Lines: TStrings; const Title: String; const Coeffs: DoubleArray);
  protected
    procedure LoadValues; override;
  public
    class function PageCaption: String; override;
    class function Supports(ASpectrometer: TSpectrometer): Boolean; override;
  end;

implementation

{$R *.lfm}

var
  DotFormat: TFormatSettings;

{ TSeaBreezeCalibrationPage }

class function TSeaBreezeCalibrationPage.PageCaption: String;
begin
  Result := 'Calibration data';
end;

class function TSeaBreezeCalibrationPage.Supports(ASpectrometer: TSpectrometer): Boolean;
begin
  Result := (ASpectrometer is TSeaBreezeSpectrometer) and
    ([cpNonlinearity, cpStrayLight, cpIrradianceCal] * ASpectrometer.Capabilities <> []);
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

procedure TSeaBreezeCalibrationPage.LoadValues;
var
  Dev: TSeaBreezeSpectrometer;
  Irr: DoubleArray;
  L: TStringList;
begin
  Dev := TSeaBreezeSpectrometer(Spectrometer);
  L := TStringList.Create;
  try
    if cpNonlinearity in Dev.Capabilities then
      AddCoefficients(L, 'Nonlinearity correction', Dev.ReadNonlinearityCoeffs);
    if cpStrayLight in Dev.Capabilities then
      AddCoefficients(L, 'Stray light correction', Dev.ReadStrayLightCoeffs);
    if cpIrradianceCal in Dev.Capabilities then
    begin
      Irr := Dev.ReadIrradianceCalibration;
      if Length(Irr) = 0 then
        L.Add('Irradiance calibration: not stored in this spectrometer')
      else
        L.Add(Format('Irradiance calibration: %d values, from %s to %s', [Length(Irr),
          FloatToStrF(MinValue(Irr), ffGeneral, 6, 2, DotFormat),
          FloatToStrF(MaxValue(Irr), ffGeneral, 6, 2, DotFormat)]));
    end;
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
