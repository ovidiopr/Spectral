// Registers the Ocean Optics (SeaBreeze) pages of the configuration dialog
unit uSeaBreezePages;

{$mode objfpc}{$H+}

interface

uses
  uSpectrometerPage, uSeaBreezeWavelengthPage, uSeaBreezeTECPage, uSeaBreezeCalibrationPage;

implementation

initialization
  RegisterSpectrometerPage(TSeaBreezeWavelengthPage);
  RegisterSpectrometerPage(TSeaBreezeTECPage);
  RegisterSpectrometerPage(TSeaBreezeCalibrationPage);

end.
