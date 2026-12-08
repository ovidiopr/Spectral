// Spectrometer configuration dialog: the General page plus the pages registered by the drivers
unit uSpectrometerConfigDlg;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Dialogs, ComCtrls, ButtonPanel, uSpectrometer,
  uSpectrometerPage, uGeneralPage;

type

  { TSpectrometerConfigForm }

  TSpectrometerConfigForm = class(TForm)
    ButtonPanel: TButtonPanel;
    PageControl: TPageControl;
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  private
    FPages: TFPList;
    function GetPage(Index: Integer): TSpectrometerPage;
    procedure AddPage(AClass: TSpectrometerPageClass; ASpectrometer: TSpectrometer);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BuildPages(ASpectrometer: TSpectrometer);
  end;

  { TSpectrometerConfigDialog }

  TSpectrometerConfigDialog = class(TComponent)
  private
    FSpectrometer: TSpectrometer;
    FTitle: String;
  public
    // Shows the dialog; True when the user accepted and the changes were applied
    function Execute: Boolean;

    property Spectrometer: TSpectrometer read FSpectrometer write FSpectrometer;
  published
    // Window caption; the default caption is used when empty
    property Title: String read FTitle write FTitle;
  end;

implementation

{$R *.lfm}

{ TSpectrometerConfigForm }

constructor TSpectrometerConfigForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPages := TFPList.Create;
end;

destructor TSpectrometerConfigForm.Destroy;
begin
  FPages.Free;
  inherited Destroy;
end;

function TSpectrometerConfigForm.GetPage(Index: Integer): TSpectrometerPage;
begin
  Result := TSpectrometerPage(FPages[Index]);
end;

procedure TSpectrometerConfigForm.AddPage(AClass: TSpectrometerPageClass;
  ASpectrometer: TSpectrometer);
var
  Sheet: TTabSheet;
  Page: TSpectrometerPage;
begin
  Sheet := PageControl.AddTabSheet;
  Sheet.Caption := AClass.PageCaption;
  // Each page is owned by its sheet, so component names never clash
  Page := AClass.Create(Sheet);
  Page.Parent := Sheet;
  Page.Align := alClient;
  FPages.Add(Page);
  Page.LoadFrom(ASpectrometer);
end;

procedure TSpectrometerConfigForm.BuildPages(ASpectrometer: TSpectrometer);
var
  i: Integer;
begin
  AddPage(TGeneralPage, ASpectrometer);
  for i := 0 to SpectrometerPageCount - 1 do
    if SpectrometerPageClass(i).Supports(ASpectrometer) then
      AddPage(SpectrometerPageClass(i), ASpectrometer);
  PageControl.ActivePageIndex := 0;
end;

procedure TSpectrometerConfigForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
var
  i: Integer;
  Msg: String;
begin
  if ModalResult <> mrOK then Exit;
  for i := 0 to FPages.Count - 1 do
    if not GetPage(i).Validate(Msg) then
    begin
      PageControl.ActivePage := GetPage(i).Parent as TTabSheet;
      MessageDlg(PageControl.ActivePage.Caption, Msg, mtError, [mbOK], 0);
      CanClose := False;
      Exit;
    end;
  for i := 0 to FPages.Count - 1 do
    GetPage(i).ApplyChanges;
end;

{ TSpectrometerConfigDialog }

function TSpectrometerConfigDialog.Execute: Boolean;
var
  Form: TSpectrometerConfigForm;
begin
  Result := False;
  if FSpectrometer = nil then Exit;
  Form := TSpectrometerConfigForm.Create(nil);
  try
    if FTitle <> '' then Form.Caption := FTitle;
    Form.BuildPages(FSpectrometer);
    Result := Form.ShowModal = mrOK;
  finally
    Form.Free;
  end;
end;

end.
