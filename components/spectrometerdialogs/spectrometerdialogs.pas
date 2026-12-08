{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit SpectrometerDialogs;

{$warn 5023 off : no warning about unused units}
interface

uses
  uSpectrometerPage, uGeneralPage, uSpectrometerConfigDlg, 
  uSeaBreezeWavelengthPage, uSeaBreezeTECPage, uSeaBreezeCalibrationPage, 
  uSeaBreezePages, SpectrometerDialogsReg, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('SpectrometerDialogsReg', @SpectrometerDialogsReg.Register);
end;

initialization
  RegisterPackage('SpectrometerDialogs', @Register);
end.
