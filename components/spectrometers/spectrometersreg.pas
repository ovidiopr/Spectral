// Registers the spectrometer components on the Spectral palette page
unit SpectrometersReg;

{$mode objfpc}{$H+}

interface

uses
  Classes, uSpectrometerManager;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('Spectral', [TSpectrometerManager]);
end;

end.
