unit SptTypes;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, uSpectrometer;

type
  PByte  = ^Byte;
  PChar  = ^Char;
  PDouble  = ^Double;
  PLongInt  = ^LongInt;
  PSingle  = ^Single;

  ByteArray = Array of Byte;
  // Shared with the spectrometers package so the arrays stay assignment-compatible
  LongIntArray = uSpectrometer.LongIntArray;
  DoubleArray = uSpectrometer.DoubleArray;

  TSptData = Array [0..1] of DoubleArray;

  TSaveState = (ssUnconfigured, ssConfigured, ssRunning, ssPaused);
  TDataType = (dtScope, dtScopeBgnd, dtAbsorbance, dtTransmittance, dtReflectance, dtIrradiance, dtRaman);

const
  DataTypeNames: Array[0..6] of String = ('Scope', 'Scope - Background', 'Absorbance',
                                          'Transmittance', 'Reflectance', 'Irradiance', 'Raman') ;
  DataTypeUnits: Array[0..6] of String = ('Counts', 'Counts', 'Optical density',
                                          'Transmittance', 'Reflectance', 'Counts', 'Counts') ;

implementation

end.

