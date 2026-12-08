// Registers the spectrometer dialog components on the Spectral palette page
unit SpectrometerDialogsReg;

{$mode objfpc}{$H+}

interface

uses
  Classes, LResources, uSpectrometerConfigDlg;

procedure Register;

implementation

procedure Register;
begin
  RegisterComponents('Spectral', [TSpectrometerConfigDialog]);
end;

initialization
  {$I spectrometerdialogs.lrs}

end.
