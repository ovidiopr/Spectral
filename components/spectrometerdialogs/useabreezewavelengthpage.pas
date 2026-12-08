// Ocean Optics page: wavelength calibration coefficients stored in the EEPROM
unit uSeaBreezeWavelengthPage;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, uSpectrometer,
  uSpectrometerPage, uSeaBreezeDriver;

type

  { TSeaBreezeWavelengthPage }

  TSeaBreezeWavelengthPage = class(TSpectrometerPage)
    btnReload: TButton;
    btnWrite: TButton;
    edC0: TEdit;
    edC1: TEdit;
    edC2: TEdit;
    edC3: TEdit;
    gbCoefficients: TGroupBox;
    lblC0: TLabel;
    lblC1: TLabel;
    lblC2: TLabel;
    lblC3: TLabel;
    lblNote: TLabel;
    lblRange: TLabel;
    lblRangeTxt: TLabel;
    pnlButtons: TPanel;
    procedure btnReloadClick(Sender: TObject);
    procedure btnWriteClick(Sender: TObject);
  private
    function CoeffEdit(Index: Integer): TEdit;
    function ReadEdits(out Coeffs: DoubleArray; out ErrorMsg: String): Boolean;
    function SaveBackup(const Coeffs: DoubleArray; out FileName: String): Boolean;
    procedure ShowCoefficients;
  protected
    procedure LoadValues; override;
  public
    class function PageCaption: String; override;
    class function Supports(ASpectrometer: TSpectrometer): Boolean; override;
  end;

implementation

{$R *.lfm}

const
  DialogTitle = 'Wavelength calibration';

var
  DotFormat: TFormatSettings;

{ TSeaBreezeWavelengthPage }

class function TSeaBreezeWavelengthPage.PageCaption: String;
begin
  Result := 'Wavelength';
end;

class function TSeaBreezeWavelengthPage.Supports(ASpectrometer: TSpectrometer): Boolean;
begin
  Result := (ASpectrometer is TSeaBreezeSpectrometer) and (cpEEPROM in ASpectrometer.Capabilities);
end;

function TSeaBreezeWavelengthPage.CoeffEdit(Index: Integer): TEdit;
begin
  case Index of
    0: Result := edC0;
    1: Result := edC1;
    2: Result := edC2;
  else
    Result := edC3;
  end;
end;

procedure TSeaBreezeWavelengthPage.LoadValues;
var
  i: Integer;
  CanWrite: Boolean;
begin
  CanWrite := cpWavelengthCalWrite in Spectrometer.Capabilities;
  for i := 0 to 3 do CoeffEdit(i).ReadOnly := not CanWrite;
  btnWrite.Enabled := CanWrite;
  ShowCoefficients;
end;

procedure TSeaBreezeWavelengthPage.ShowCoefficients;
var
  C, WL: DoubleArray;
  i: Integer;
begin
  C := Spectrometer.WavelengthCoeffs;
  // Same format as the one written to the EEPROM, so what is shown is what gets written
  for i := 0 to 3 do
    if i < Length(C) then
      CoeffEdit(i).Text := FloatToStrF(C[i], ffExponent, 8, 2, DotFormat)
    else
      CoeffEdit(i).Text := '';
  WL := Spectrometer.Wavelengths;
  if Length(WL) > 0 then
    lblRange.Caption := Format('%.2f to %.2f nm', [WL[0], WL[High(WL)]])
  else
    lblRange.Caption := '-';
end;

function TSeaBreezeWavelengthPage.ReadEdits(out Coeffs: DoubleArray; out ErrorMsg: String): Boolean;
var
  i: Integer;
  S: String;
begin
  Result := False;
  ErrorMsg := '';
  Coeffs := nil;
  SetLength(Coeffs, 4);
  for i := 0 to 3 do
  begin
    S := StringReplace(Trim(CoeffEdit(i).Text), ',', '.', [rfReplaceAll]);
    if not TryStrToFloat(S, Coeffs[i], DotFormat) then
    begin
      ErrorMsg := Format('Coefficient C%d is not a valid number.', [i]);
      CoeffEdit(i).SetFocus;
      Exit;
    end;
  end;
  Result := True;
end;

function TSeaBreezeWavelengthPage.SaveBackup(const Coeffs: DoubleArray; out FileName: String): Boolean;
var
  Dir, Serial: String;
  L: TStringList;
  i: Integer;
begin
  Result := False;
  Serial := Spectrometer.SerialNumber;
  for i := 1 to Length(Serial) do
    if not (Serial[i] in ['0'..'9', 'A'..'Z', 'a'..'z', '-', '_']) then Serial[i] := '_';
  Dir := IncludeTrailingPathDelimiter(GetAppConfigDir(False)) + 'calibration';
  FileName := IncludeTrailingPathDelimiter(Dir) +
    Format('wavelength-%s-%s.txt', [Serial, FormatDateTime('yyyymmdd-hhnnss', Now)]);
  if not ForceDirectories(Dir) then Exit;
  L := TStringList.Create;
  try
    L.Add(Format('# Wavelength calibration of %s %s saved on %s',
      [Spectrometer.DeviceName, Spectrometer.SerialNumber, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now)]));
    for i := 0 to High(Coeffs) do
      L.Add(Format('C%d=%s', [i, FloatToStrF(Coeffs[i], ffExponent, 17, 2, DotFormat)]));
    try
      L.SaveToFile(FileName);
      Result := True;
    except
      Result := False;
    end;
  finally
    L.Free;
  end;
end;

procedure TSeaBreezeWavelengthPage.btnReloadClick(Sender: TObject);
begin
  if TSeaBreezeSpectrometer(Spectrometer).ReloadWavelengths then
    ShowCoefficients
  else
  begin
    ShowCoefficients;
    MessageDlg(DialogTitle, 'The wavelengths could not be read from the spectrometer.', mtWarning, [mbOK], 0);
  end;
end;

procedure TSeaBreezeWavelengthPage.btnWriteClick(Sender: TObject);
var
  NewCoeffs, OldCoeffs: DoubleArray;
  Msg, BackupFile: String;
begin
  if not ReadEdits(NewCoeffs, Msg) then
  begin
    MessageDlg(DialogTitle, Msg, mtError, [mbOK], 0);
    Exit;
  end;
  if MessageDlg(DialogTitle,
    Format('Write the new wavelength calibration to the EEPROM of %s %s?',
      [Spectrometer.DeviceName, Spectrometer.SerialNumber]) + LineEnding +
    'The current values are saved to a backup file first.',
    mtConfirmation, [mbYes, mbNo], 0) <> mrYes then Exit;

  OldCoeffs := Spectrometer.WavelengthCoeffs;
  if Length(OldCoeffs) < 4 then
  begin
    MessageDlg(DialogTitle, 'The current calibration cannot be read; nothing was written.', mtError, [mbOK], 0);
    Exit;
  end;
  if not SaveBackup(OldCoeffs, BackupFile) then
  begin
    MessageDlg(DialogTitle, Format('The backup file %s cannot be written; nothing was written.', [BackupFile]),
      mtError, [mbOK], 0);
    Exit;
  end;

  Screen.Cursor := crHourGlass;
  try
    if Spectrometer.WriteWavelengthCoeffs(NewCoeffs) then
      Msg := ''
    else
      Msg := 'The wavelength calibration could not be written completely.';
  finally
    Screen.Cursor := crDefault;
  end;
  ShowCoefficients;
  if Msg = '' then
    MessageDlg(DialogTitle, 'The wavelength calibration was written.' + LineEnding +
      'Previous values: ' + BackupFile, mtInformation, [mbOK], 0)
  else
    MessageDlg(DialogTitle, Msg + LineEnding + 'Previous values: ' + BackupFile, mtError, [mbOK], 0);
end;

initialization
  DotFormat := DefaultFormatSettings;
  DotFormat.DecimalSeparator := '.';
  DotFormat.ThousandSeparator := #0;

end.
