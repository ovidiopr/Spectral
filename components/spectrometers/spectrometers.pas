{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit Spectrometers;

{$warn 5023 off : no warning about unused units}
interface

uses
  uSpectrometer, uSpectrometerManager, uSeaBreezeAPI, uSeaBreezeDriver, 
  uSimSpectrometer, SpectrometersReg, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('SpectrometersReg', @SpectrometersReg.Register);
end;

initialization
  RegisterPackage('Spectrometers', @Register);
end.
