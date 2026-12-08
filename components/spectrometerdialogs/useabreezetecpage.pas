// Ocean Optics page: thermoelectric cooler set point and detector temperature
unit uSeaBreezeTECPage;

{$mode objfpc}{$H+}
{$codepage utf8}

interface

uses
  Classes, SysUtils, Math, Forms, Controls, StdCtrls, ExtCtrls, Dialogs, uSciEdit,
  uSpectrometer, uSpectrometerPage, uSeaBreezeDriver;

type

  { TSeaBreezeTECPage }

  TSeaBreezeTECPage = class(TSpectrometerPage)
    btnReadNow: TButton;
    chbAutoUpdate: TCheckBox;
    chbTEC: TCheckBox;
    gbCooler: TGroupBox;
    gbTemperature: TGroupBox;
    lblSetPoint: TLabel;
    lblTemp: TLabel;
    lblTempTxt: TLabel;
    seInterval: TSciEdit;
    seSetPoint: TSciEdit;
    Timer: TTimer;
    procedure btnReadNowClick(Sender: TObject);
    procedure chbAutoUpdateChange(Sender: TObject);
    procedure chbTECChange(Sender: TObject);
    procedure seIntervalUserEdit(Sender: TObject);
    procedure TimerTimer(Sender: TObject);
  private
    FLoading: Boolean;
    FEnableTouched: Boolean;
    function Device: TSeaBreezeSpectrometer;
    procedure ReadTemperature;
    procedure UpdateTimer;
  protected
    procedure LoadValues; override;
  public
    class function PageCaption: String; override;
    class function Supports(ASpectrometer: TSpectrometer): Boolean; override;
    function Validate(out ErrorMsg: String): Boolean; override;
    procedure ApplyChanges; override;
  end;

implementation

{$R *.lfm}

{ TSeaBreezeTECPage }

class function TSeaBreezeTECPage.PageCaption: String;
begin
  Result := 'Cooler';
end;

class function TSeaBreezeTECPage.Supports(ASpectrometer: TSpectrometer): Boolean;
begin
  Result := (ASpectrometer is TSeaBreezeSpectrometer) and (cpThermoElectric in ASpectrometer.Capabilities);
end;

function TSeaBreezeTECPage.Device: TSeaBreezeSpectrometer;
begin
  Result := TSeaBreezeSpectrometer(Spectrometer);
end;

procedure TSeaBreezeTECPage.LoadValues;
begin
  FLoading := True;
  try
    // SeaBreeze cannot read the cooler settings back, so only values written by this program are known
    if IsNan(Device.TECSetPoint) then
      seSetPoint.Text := ''
    else
      seSetPoint.ValueAs['°C'] := Device.TECSetPoint;
    chbTEC.Checked := Device.TECEnabled;
    FEnableTouched := False;
  finally
    FLoading := False;
  end;
  ReadTemperature;
end;

procedure TSeaBreezeTECPage.ReadTemperature;
var
  T: Double;
begin
  if Device.ReadTECTemperature(T) then
    lblTemp.Caption := Format('%.1f °C', [T])
  else
    lblTemp.Caption := 'not available';
end;

procedure TSeaBreezeTECPage.UpdateTimer;
begin
  if chbAutoUpdate.Checked and (seInterval.State = sesValid) then
  begin
    Timer.Interval := Max(200, Round(seInterval.ValueAs['ms']));
    Timer.Enabled := True;
  end
  else
    Timer.Enabled := False;
end;

procedure TSeaBreezeTECPage.btnReadNowClick(Sender: TObject);
begin
  ReadTemperature;
end;

procedure TSeaBreezeTECPage.chbAutoUpdateChange(Sender: TObject);
begin
  UpdateTimer;
end;

procedure TSeaBreezeTECPage.chbTECChange(Sender: TObject);
begin
  if not FLoading then FEnableTouched := True;
end;

procedure TSeaBreezeTECPage.seIntervalUserEdit(Sender: TObject);
begin
  UpdateTimer;
end;

procedure TSeaBreezeTECPage.TimerTimer(Sender: TObject);
begin
  ReadTemperature;
end;

function TSeaBreezeTECPage.Validate(out ErrorMsg: String): Boolean;
begin
  ErrorMsg := '';
  Result := seSetPoint.State in [sesEmpty, sesValid];
  if not Result then ErrorMsg := 'The set point is not a valid temperature.';
end;

procedure TSeaBreezeTECPage.ApplyChanges;
var
  SetPoint: Double;
  Ok: Boolean;
begin
  Timer.Enabled := False;
  Ok := True;
  // An empty set point or an untouched checkbox leaves the hardware as it is
  if seSetPoint.State = sesValid then
  begin
    SetPoint := seSetPoint.ValueAs['°C'];
    if IsNan(Device.TECSetPoint) or not SameValue(SetPoint, Device.TECSetPoint, 1e-3) then
      Ok := Device.SetTECSetPoint(SetPoint);
  end;
  if FEnableTouched then
    Ok := Device.SetTECEnabled(chbTEC.Checked) and Ok;
  if not Ok then
    MessageDlg('Cooler', 'The cooler settings could not be written to the spectrometer.', mtError, [mbOK], 0);
end;

end.
