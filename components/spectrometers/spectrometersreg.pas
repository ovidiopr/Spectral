// Registers the spectrometer components on the Spectral palette page
unit SpectrometersReg;

{$mode objfpc}{$H+}

interface

uses
  Classes, LResources, uSpectrometerManager;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('Spectral', [TSpectrometerManager]);
end;

initialization
  {$I spectrometers.lrs}

end.
