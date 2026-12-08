// Base frame of the configuration dialog pages and registry of the pages supplied by drivers
unit uSpectrometerPage;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, uSpectrometer;

type

  { TSpectrometerPage }

  TSpectrometerPage = class(TFrame)
  private
    FSpectrometer: TSpectrometer;
  protected
    // Fills the controls from Spectrometer, which is already assigned
    procedure LoadValues; virtual;
  public
    class function PageCaption: String; virtual;
    // True when the page applies to this spectrometer
    class function Supports(ASpectrometer: TSpectrometer): Boolean; virtual;
    procedure LoadFrom(ASpectrometer: TSpectrometer);
    // Returns False with a message when an edited value cannot be applied
    function Validate(out ErrorMsg: String): Boolean; virtual;
    // Sends the edited values to the spectrometer when the dialog is accepted
    procedure ApplyChanges; virtual;

    property Spectrometer: TSpectrometer read FSpectrometer;
  end;

  TSpectrometerPageClass = class of TSpectrometerPage;

// Pages are shown after the General page in registration order
procedure RegisterSpectrometerPage(AClass: TSpectrometerPageClass);
function SpectrometerPageCount: Integer;
function SpectrometerPageClass(Index: Integer): TSpectrometerPageClass;

implementation

{$R *.lfm}

var
  PageClasses: TFPList = nil;

procedure RegisterSpectrometerPage(AClass: TSpectrometerPageClass);
begin
  if PageClasses = nil then PageClasses := TFPList.Create;
  if PageClasses.IndexOf(Pointer(AClass)) < 0 then PageClasses.Add(Pointer(AClass));
end;

function SpectrometerPageCount: Integer;
begin
  if PageClasses = nil then
    Result := 0
  else
    Result := PageClasses.Count;
end;

function SpectrometerPageClass(Index: Integer): TSpectrometerPageClass;
begin
  Result := TSpectrometerPageClass(PageClasses[Index]);
end;

{ TSpectrometerPage }

procedure TSpectrometerPage.LoadValues;
begin
end;

class function TSpectrometerPage.PageCaption: String;
begin
  Result := ClassName;
end;

class function TSpectrometerPage.Supports(ASpectrometer: TSpectrometer): Boolean;
begin
  Result := ASpectrometer <> nil;
end;

procedure TSpectrometerPage.LoadFrom(ASpectrometer: TSpectrometer);
begin
  FSpectrometer := ASpectrometer;
  if FSpectrometer <> nil then LoadValues;
end;

function TSpectrometerPage.Validate(out ErrorMsg: String): Boolean;
begin
  ErrorMsg := '';
  Result := True;
end;

procedure TSpectrometerPage.ApplyChanges;
begin
end;

finalization
  FreeAndNil(PageClasses);

end.
