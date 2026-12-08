// General page of the configuration dialog, valid for every spectrometer
unit uGeneralPage;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, StdCtrls, Spin, uSciEdit, uSpectrometer,
  uSpectrometerPage;

type

  { TGeneralPage }

  TGeneralPage = class(TSpectrometerPage)
    cbTriggerMode: TComboBox;
    chbDark: TCheckBox;
    chbStrobe: TCheckBox;
    gbAcquisition: TGroupBox;
    gbDevice: TGroupBox;
    gbTrigger: TGroupBox;
    lblBoxcar: TLabel;
    lblDriver: TLabel;
    lblDriverTxt: TLabel;
    lblFirmware: TLabel;
    lblFirmwareTxt: TLabel;
    lblHardware: TLabel;
    lblHardwareTxt: TLabel;
    lblIntTime: TLabel;
    lblLibrary: TLabel;
    lblLibraryTxt: TLabel;
    lblModel: TLabel;
    lblModelTxt: TLabel;
    lblNoScans: TLabel;
    lblPixels: TLabel;
    lblPixelsTxt: TLabel;
    lblRange: TLabel;
    lblRangeTxt: TLabel;
    lblSerial: TLabel;
    lblSerialTxt: TLabel;
    lblTrigger: TLabel;
    seBoxcar: TSpinEdit;
    seIntTime: TSciEdit;
    seNoScans: TSpinEdit;
  protected
    procedure LoadValues; override;
  public
    class function PageCaption: String; override;
    function Validate(out ErrorMsg: String): Boolean; override;
    procedure ApplyChanges; override;
  end;

implementation

{$R *.lfm}

function TextOrDash(const S: String): String;
begin
  if Trim(S) = '' then
    Result := '-'
  else
    Result := S;
end;

{ TGeneralPage }

class function TGeneralPage.PageCaption: String;
begin
  Result := 'General';
end;

procedure TGeneralPage.LoadValues;
var
  WL: DoubleArray;
  Caps: TSpectrometerCapabilities;
begin
  Caps := Spectrometer.Capabilities;

  lblModel.Caption := TextOrDash(Spectrometer.DeviceName);
  lblSerial.Caption := TextOrDash(Spectrometer.SerialNumber);
  lblHardware.Caption := TextOrDash(Spectrometer.HardwareRevision);
  lblFirmware.Caption := TextOrDash(Spectrometer.FirmwareRevision);
  lblPixels.Caption := IntToStr(Spectrometer.PixelCount);
  WL := Spectrometer.Wavelengths;
  if Length(WL) > 0 then
    lblRange.Caption := Format('%.2f to %.2f nm', [WL[0], WL[High(WL)]])
  else
    lblRange.Caption := '-';
  if Spectrometer.Driver <> nil then
  begin
    lblDriver.Caption := Spectrometer.Driver.DriverName;
    lblLibrary.Caption := TextOrDash(Spectrometer.Driver.LibraryFile);
  end;
  lblLibrary.Hint := lblLibrary.Caption;

  seIntTime.ValueAs['us'] := Spectrometer.IntegrationTime;
  seIntTime.Hint := Format('Integration time, from %g ms to %g ms',
    [Spectrometer.MinimumIntegrationTime / 1000, Spectrometer.MaximumIntegrationTime / 1000]);
  seNoScans.Value := Spectrometer.ScansToAverage;
  seBoxcar.Value := Spectrometer.BoxcarWidth;

  chbStrobe.Checked := Spectrometer.StrobeLampEnabled;
  chbStrobe.Enabled := cpStrobeLamp in Caps;
  chbDark.Checked := Spectrometer.ElectricDarkEnabled;
  chbDark.Enabled := cpElectricDark in Caps;

  if (Spectrometer.TriggerMode >= 0) and (Spectrometer.TriggerMode < cbTriggerMode.Items.Count) then
    cbTriggerMode.ItemIndex := Spectrometer.TriggerMode
  else
    cbTriggerMode.ItemIndex := 0;
  gbTrigger.Enabled := cpTriggerMode in Caps;
end;

function TGeneralPage.Validate(out ErrorMsg: String): Boolean;
var
  T: Int64;
begin
  Result := False;
  if seIntTime.State <> sesValid then
  begin
    ErrorMsg := 'The integration time is not a valid time.';
    Exit;
  end;
  T := Round(seIntTime.ValueAs['us']);
  if (T < Spectrometer.MinimumIntegrationTime) or
     ((Spectrometer.MaximumIntegrationTime > 0) and (T > Spectrometer.MaximumIntegrationTime)) then
  begin
    ErrorMsg := Format('The integration time must be between %g ms and %g ms.',
      [Spectrometer.MinimumIntegrationTime / 1000, Spectrometer.MaximumIntegrationTime / 1000]);
    Exit;
  end;
  ErrorMsg := '';
  Result := True;
end;

procedure TGeneralPage.ApplyChanges;
begin
  Spectrometer.IntegrationTime := DWord(Round(seIntTime.ValueAs['us']));
  Spectrometer.ScansToAverage := Word(seNoScans.Value);
  Spectrometer.BoxcarWidth := Byte(seBoxcar.Value);
  if chbStrobe.Enabled then Spectrometer.StrobeLampEnabled := chbStrobe.Checked;
  if chbDark.Enabled then Spectrometer.ElectricDarkEnabled := chbDark.Checked;
  if gbTrigger.Enabled and (cbTriggerMode.ItemIndex <> Spectrometer.TriggerMode) then
    Spectrometer.TriggerMode := cbTriggerMode.ItemIndex;
end;

end.
