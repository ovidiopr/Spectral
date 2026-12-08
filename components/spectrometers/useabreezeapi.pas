// Pascal binding for the SeaBreeze C API (sbapi_* functions of SeaBreezeAPI.h, MIT license)
unit uSeaBreezeAPI;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, DynLibs, ctypes;

const
  {$if defined(windows)}
  SeaBreezeLibName = 'SeaBreeze.dll';
  {$elseif defined(darwin)}
  SeaBreezeLibName = 'libseabreeze.dylib';
  {$else}
  SeaBreezeLibName = 'libseabreeze.so';
  {$endif}

  SB_ERROR_SUCCESS = 0;
  SB_ERROR_INVALID_ERROR = 1;
  SB_ERROR_NO_DEVICE = 2;
  SB_ERROR_FAILED_TO_CLOSE = 3;
  SB_ERROR_NOT_IMPLEMENTED = 4;
  SB_ERROR_FEATURE_NOT_FOUND = 5;
  SB_ERROR_TRANSFER_ERROR = 6;
  SB_ERROR_BAD_USER_BUFFER = 7;
  SB_ERROR_INPUT_OUT_OF_BOUNDS = 8;
  SB_ERROR_SPECTROMETER_SATURATED = 9;
  SB_ERROR_VALUE_NOT_FOUND = 10;

var
  SB_initialize: procedure; cdecl;
  SB_shutdown: procedure; cdecl;
  SB_add_TCPIPv4_device_location: function(deviceTypeName: PAnsiChar; ipAddress: PAnsiChar; port: cuint): cint; cdecl;
  SB_add_RS232_device_location: function(deviceTypeName: PAnsiChar; deviceBusPath: PAnsiChar; baud: cuint): cint; cdecl;
  SB_probe_devices: function: cint; cdecl;
  SB_get_number_of_device_ids: function: cint; cdecl;
  SB_get_device_ids: function(ids: pclong; max_ids: cuint): cint; cdecl;
  SB_open_device: function(id: clong; error_code: pcint): cint; cdecl;
  SB_close_device: procedure(id: clong; error_code: pcint); cdecl;
  SB_get_error_string: function(error_code: cint): PAnsiChar; cdecl;
  SB_get_device_type: function(id: clong; error_code: pcint; buffer: PAnsiChar; length: cuint): cint; cdecl;
  SB_get_device_usb_endpoint_primary_out: function(id: clong; error_code: pcint): cuchar; cdecl;
  SB_get_device_usb_endpoint_primary_in: function(id: clong; error_code: pcint): cuchar; cdecl;
  SB_get_device_usb_endpoint_secondary_out: function(id: clong; error_code: pcint): cuchar; cdecl;
  SB_get_device_usb_endpoint_secondary_in: function(id: clong; error_code: pcint): cuchar; cdecl;
  SB_get_device_usb_endpoint_secondary_in2: function(id: clong; error_code: pcint): cuchar; cdecl;
  SB_get_number_of_raw_usb_bus_access_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_raw_usb_bus_access_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_raw_usb_bus_access_read: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: pcuchar; buffer_length: cint; endpoint: cuchar): cint; cdecl;
  SB_raw_usb_bus_access_write: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: pcuchar; buffer_length: cint; endpoint: cuchar): cint; cdecl;
  SB_get_number_of_serial_number_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_serial_number_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_get_serial_number: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: PAnsiChar; buffer_length: cint): cint; cdecl;
  SB_get_serial_number_maximum_length: function(deviceID: clong; featureID: clong; error_code: pcint): cuchar; cdecl;
  SB_get_number_of_spectrometer_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_spectrometer_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_spectrometer_set_trigger_mode: procedure(deviceID: clong; featureID: clong; error_code: pcint; mode: cint); cdecl;
  SB_spectrometer_set_integration_time_micros: procedure(deviceID: clong; featureID: clong; error_code: pcint; integration_time_micros: culong); cdecl;
  SB_spectrometer_get_minimum_integration_time_micros: function(deviceID: clong; featureID: clong; error_code: pcint): clong; cdecl;
  SB_spectrometer_get_maximum_intensity: function(deviceID: clong; featureID: clong; error_code: pcint): cdouble; cdecl;
  SB_spectrometer_get_formatted_spectrum_length: function(deviceID: clong; featureID: clong; error_code: pcint): cint; cdecl;
  SB_spectrometer_get_formatted_spectrum: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: pcdouble; buffer_length: cint): cint; cdecl;
  SB_spectrometer_get_unformatted_spectrum_length: function(deviceID: clong; featureID: clong; error_code: pcint): cint; cdecl;
  SB_spectrometer_get_unformatted_spectrum: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: pcuchar; buffer_length: cint): cint; cdecl;
  SB_spectrometer_get_wavelengths: function(deviceID: clong; featureID: clong; error_code: pcint; wavelengths: pcdouble; length: cint): cint; cdecl;
  SB_spectrometer_get_electric_dark_pixel_count: function(deviceID: clong; featureID: clong; error_code: pcint): cint; cdecl;
  SB_spectrometer_get_electric_dark_pixel_indices: function(deviceID: clong; featureID: clong; error_code: pcint; indices: pcint; length: cint): cint; cdecl;
  SB_get_number_of_pixel_binning_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_pixel_binning_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_binning_set_pixel_binning_factor: procedure(deviceID: clong; featureID: clong; error_code: pcint; factor: cuchar); cdecl;
  SB_binning_get_pixel_binning_factor: function(deviceID: clong; featureID: clong; error_code: pcint): cuchar; cdecl;
  SB_binning_set_default_pixel_binning_factor: procedure(deviceID: clong; featureID: clong; error_code: pcint; factor: cuchar); cdecl;
  SB_binning_reset_default_pixel_binning_factor: procedure(deviceID: clong; featureID: clong; error_code: pcint); cdecl;
  SB_binning_get_default_pixel_binning_factor: function(deviceID: clong; featureID: clong; error_code: pcint): cuchar; cdecl;
  SB_binning_get_max_pixel_binning_factor: function(deviceID: clong; featureID: clong; error_code: pcint): cuchar; cdecl;
  SB_get_number_of_shutter_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_shutter_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_shutter_set_shutter_open: procedure(deviceID: clong; featureID: clong; error_code: pcint; opened: cuchar); cdecl;
  SB_get_number_of_light_source_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_light_source_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_light_source_get_count: function(deviceID: clong; featureID: clong; error_code: pcint): cint; cdecl;
  SB_light_source_has_enable: function(deviceID: clong; featureID: clong; error_code: pcint; light_source_index: cint): cuchar; cdecl;
  SB_light_source_is_enabled: function(deviceID: clong; featureID: clong; error_code: pcint; light_source_index: cint): cuchar; cdecl;
  SB_light_source_set_enable: procedure(deviceID: clong; featureID: clong; error_code: pcint; light_source_index: cint; enable: cuchar); cdecl;
  SB_light_source_has_variable_intensity: function(deviceID: clong; featureID: clong; error_code: pcint; light_source_index: cint): cuchar; cdecl;
  SB_light_source_get_intensity: function(deviceID: clong; featureID: clong; error_code: pcint; light_source_index: cint): cdouble; cdecl;
  SB_light_source_set_intensity: procedure(deviceID: clong; featureID: clong; error_code: pcint; light_source_index: cint; intensity: cdouble); cdecl;
  SB_get_number_of_lamp_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_lamp_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_lamp_set_lamp_enable: procedure(deviceID: clong; featureID: clong; error_code: pcint; lamp_enable: cuchar); cdecl;
  SB_get_number_of_continuous_strobe_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_continuous_strobe_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_continuous_strobe_set_continuous_strobe_enable: procedure(deviceID: clong; featureID: clong; error_code: pcint; enable: cuchar); cdecl;
  SB_continuous_strobe_set_continuous_strobe_period_micros: procedure(deviceID: clong; featureID: clong; error_code: pcint; period_micros: culong); cdecl;
  SB_get_number_of_eeprom_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_eeprom_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_eeprom_read_slot: function(deviceID: clong; featureID: clong; error_code: pcint; slot_number: cint; buffer: pcuchar; buffer_length: cint): cint; cdecl;
  SB_get_number_of_irrad_cal_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_irrad_cal_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_irrad_calibration_read: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: pcfloat; buffer_length: cint): cint; cdecl;
  SB_irrad_calibration_write: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: pcfloat; buffer_length: cint): cint; cdecl;
  SB_irrad_calibration_has_collection_area: function(deviceID: clong; featureID: clong; error_code: pcint): cint; cdecl;
  SB_irrad_calibration_read_collection_area: function(deviceID: clong; featureID: clong; error_code: pcint): cfloat; cdecl;
  SB_irrad_calibration_write_collection_area: procedure(deviceID: clong; featureID: clong; error_code: pcint; area: cfloat); cdecl;
  SB_get_number_of_thermo_electric_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_thermo_electric_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_tec_read_temperature_degrees_C: function(deviceID: clong; featureID: clong; error_code: pcint): cdouble; cdecl;
  SB_tec_set_temperature_setpoint_degrees_C: procedure(deviceID: clong; featureID: clong; error_code: pcint; temperature_degrees_celsius: cdouble); cdecl;
  SB_tec_set_enable: procedure(deviceID: clong; featureID: clong; error_code: pcint; tec_enable: cuchar); cdecl;
  SB_get_number_of_nonlinearity_coeffs_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_nonlinearity_coeffs_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_nonlinearity_coeffs_get: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: pcdouble; max_length: cint): cint; cdecl;
  SB_get_number_of_temperature_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_temperature_features: function(deviceID: clong; error_code: pcint; temperatureFeatures: pclong; max_features: cint): cint; cdecl;
  SB_temperature_count_get: function(deviceID: clong; temperatureFeatureID: clong; error_code: pcint): cuchar; cdecl;
  SB_temperature_get: function(deviceID: clong; temperatureFeatureID: clong; error_code: pcint; index: cint): cdouble; cdecl;
  SB_temperature_get_all: function(deviceID: clong; temperatureFeatureID: clong; error_code: pcint; buffer: pcdouble; max_length: cint): cint; cdecl;
  SB_get_number_of_spectrum_processing_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_spectrum_processing_features: function(deviceID: clong; error_code: pcint; spectrumProcessingFeatures: pclong; max_features: cint): cint; cdecl;
  SB_spectrum_processing_scans_to_average_get: function(deviceID: clong; spectrumProcessingFeatureID: clong; error_code: pcint): cushort; cdecl;
  SB_spectrum_processing_scans_to_average_set: procedure(deviceID: clong; spectrumProcessingFeatureID: clong; error_code: pcint; scansToAverage: cushort); cdecl;
  SB_spectrum_processing_boxcar_width_get: function(deviceID: clong; spectrumProcessingFeatureID: clong; error_code: pcint): cuchar; cdecl;
  SB_spectrum_processing_boxcar_width_set: procedure(deviceID: clong; spectrumProcessingFeatureID: clong; error_code: pcint; boxcarWidth: cuchar); cdecl;
  SB_get_number_of_revision_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_revision_features: function(deviceID: clong; error_code: pcint; revisionFeatures: pclong; max_features: cint): cint; cdecl;
  SB_revision_hardware_get: function(deviceID: clong; revisionFeatureID: clong; error_code: pcint): cuchar; cdecl;
  SB_revision_firmware_get: function(deviceID: clong; revisionFeatureID: clong; error_code: pcint): cushort; cdecl;
  SB_get_number_of_optical_bench_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_optical_bench_features: function(deviceID: clong; error_code: pcint; opticalBenchFeatures: pclong; max_features: cint): cint; cdecl;
  SB_optical_bench_get_fiber_diameter_microns: function(deviceID: clong; opticalBenchFeatureID: clong; error_code: pcint): cushort; cdecl;
  SB_optical_bench_get_slit_width_microns: function(deviceID: clong; opticalBenchFeatureID: clong; error_code: pcint): cushort; cdecl;
  SB_optical_bench_get_id: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: PAnsiChar; buffer_length: cint): cint; cdecl;
  SB_optical_bench_get_serial_number: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: PAnsiChar; buffer_length: cint): cint; cdecl;
  SB_optical_bench_get_coating: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: PAnsiChar; buffer_length: cint): cint; cdecl;
  SB_optical_bench_get_filter: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: PAnsiChar; buffer_length: cint): cint; cdecl;
  SB_optical_bench_get_grating: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: PAnsiChar; buffer_length: cint): cint; cdecl;
  SB_get_number_of_stray_light_coeffs_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_stray_light_coeffs_features: function(deviceID: clong; error_code: pcint; features: pclong; max_features: cint): cint; cdecl;
  SB_stray_light_coeffs_get: function(deviceID: clong; featureID: clong; error_code: pcint; buffer: pcdouble; max_length: cint): cint; cdecl;
  SB_get_number_of_data_buffer_features: function(deviceID: clong; error_code: pcint): cint; cdecl;
  SB_get_data_buffer_features: function(deviceID: clong; error_code: pcint; buffer: pclong; maxLength: cuint): cint; cdecl;
  SB_data_buffer_clear: procedure(deviceID: clong; featureID: clong; error_code: pcint); cdecl;
  SB_data_buffer_get_number_of_elements: function(deviceID: clong; featureID: clong; error_code: pcint): culong; cdecl;
  SB_data_buffer_get_buffer_capacity: function(deviceID: clong; featureID: clong; error_code: pcint): culong; cdecl;
  SB_data_buffer_get_buffer_capacity_maximum: function(deviceID: clong; featureID: clong; error_code: pcint): culong; cdecl;
  SB_data_buffer_get_buffer_capacity_minimum: function(deviceID: clong; featureID: clong; error_code: pcint): culong; cdecl;
  SB_data_buffer_set_buffer_capacity: procedure(deviceID: clong; featureID: clong; error_code: pcint; capacity: culong); cdecl;
  SB_get_number_of_acquisition_delay_features: function(deviceID: clong; errorCode: pcint): cint; cdecl;
  SB_get_acquisition_delay_features: function(deviceID: clong; errorCode: pcint; buffer: pclong; maxLength: cuint): cint; cdecl;
  SB_acquisition_delay_set_delay_microseconds: procedure(deviceID: clong; featureID: clong; errorCode: pcint; delay_usec: culong); cdecl;
  SB_acquisition_delay_get_delay_microseconds: function(deviceID: clong; featureID: clong; errorCode: pcint): culong; cdecl;
  SB_acquisition_delay_get_delay_increment_microseconds: function(deviceID: clong; featureID: clong; errorCode: pcint): culong; cdecl;
  SB_acquisition_delay_get_delay_maximum_microseconds: function(deviceID: clong; featureID: clong; errorCode: pcint): culong; cdecl;
  SB_acquisition_delay_get_delay_minimum_microseconds: function(deviceID: clong; featureID: clong; errorCode: pcint): culong; cdecl;
  SB_eeprom_write_slot: function(deviceID: clong; featureID: clong; error_code: pcint; slot_number: cint; buffer: pcuchar; buffer_length: cint): cint; cdecl;

// Loads the library (default search order when ALibPath is empty) and binds all functions
function LoadSeaBreeze(const ALibPath: String = ''): Boolean;
procedure UnloadSeaBreeze;
function SeaBreezeLoaded: Boolean;
function SeaBreezeLoadError: String;
function SeaBreezeLibraryFile: String;
// Returns the text for a SeaBreeze error code
function SBErrorText(ErrorCode: cint): String;

implementation

var
  SBLib: TLibHandle = NilHandle;
  SBLoadError: String = '';
  SBLibFile: String = '';

function GetSym(const Name: String; Required: Boolean; var Missing: String): Pointer;
begin
  Result := GetProcedureAddress(SBLib, 'sbapi_' + Name);
  if (Result = nil) and Required then
    Missing := Missing + ' sbapi_' + Name;
end;

procedure ClearSymbols;
begin
  Pointer(SB_initialize) := nil;
  Pointer(SB_shutdown) := nil;
  Pointer(SB_add_TCPIPv4_device_location) := nil;
  Pointer(SB_add_RS232_device_location) := nil;
  Pointer(SB_probe_devices) := nil;
  Pointer(SB_get_number_of_device_ids) := nil;
  Pointer(SB_get_device_ids) := nil;
  Pointer(SB_open_device) := nil;
  Pointer(SB_close_device) := nil;
  Pointer(SB_get_error_string) := nil;
  Pointer(SB_get_device_type) := nil;
  Pointer(SB_get_device_usb_endpoint_primary_out) := nil;
  Pointer(SB_get_device_usb_endpoint_primary_in) := nil;
  Pointer(SB_get_device_usb_endpoint_secondary_out) := nil;
  Pointer(SB_get_device_usb_endpoint_secondary_in) := nil;
  Pointer(SB_get_device_usb_endpoint_secondary_in2) := nil;
  Pointer(SB_get_number_of_raw_usb_bus_access_features) := nil;
  Pointer(SB_get_raw_usb_bus_access_features) := nil;
  Pointer(SB_raw_usb_bus_access_read) := nil;
  Pointer(SB_raw_usb_bus_access_write) := nil;
  Pointer(SB_get_number_of_serial_number_features) := nil;
  Pointer(SB_get_serial_number_features) := nil;
  Pointer(SB_get_serial_number) := nil;
  Pointer(SB_get_serial_number_maximum_length) := nil;
  Pointer(SB_get_number_of_spectrometer_features) := nil;
  Pointer(SB_get_spectrometer_features) := nil;
  Pointer(SB_spectrometer_set_trigger_mode) := nil;
  Pointer(SB_spectrometer_set_integration_time_micros) := nil;
  Pointer(SB_spectrometer_get_minimum_integration_time_micros) := nil;
  Pointer(SB_spectrometer_get_maximum_intensity) := nil;
  Pointer(SB_spectrometer_get_formatted_spectrum_length) := nil;
  Pointer(SB_spectrometer_get_formatted_spectrum) := nil;
  Pointer(SB_spectrometer_get_unformatted_spectrum_length) := nil;
  Pointer(SB_spectrometer_get_unformatted_spectrum) := nil;
  Pointer(SB_spectrometer_get_wavelengths) := nil;
  Pointer(SB_spectrometer_get_electric_dark_pixel_count) := nil;
  Pointer(SB_spectrometer_get_electric_dark_pixel_indices) := nil;
  Pointer(SB_get_number_of_pixel_binning_features) := nil;
  Pointer(SB_get_pixel_binning_features) := nil;
  Pointer(SB_binning_set_pixel_binning_factor) := nil;
  Pointer(SB_binning_get_pixel_binning_factor) := nil;
  Pointer(SB_binning_set_default_pixel_binning_factor) := nil;
  Pointer(SB_binning_reset_default_pixel_binning_factor) := nil;
  Pointer(SB_binning_get_default_pixel_binning_factor) := nil;
  Pointer(SB_binning_get_max_pixel_binning_factor) := nil;
  Pointer(SB_get_number_of_shutter_features) := nil;
  Pointer(SB_get_shutter_features) := nil;
  Pointer(SB_shutter_set_shutter_open) := nil;
  Pointer(SB_get_number_of_light_source_features) := nil;
  Pointer(SB_get_light_source_features) := nil;
  Pointer(SB_light_source_get_count) := nil;
  Pointer(SB_light_source_has_enable) := nil;
  Pointer(SB_light_source_is_enabled) := nil;
  Pointer(SB_light_source_set_enable) := nil;
  Pointer(SB_light_source_has_variable_intensity) := nil;
  Pointer(SB_light_source_get_intensity) := nil;
  Pointer(SB_light_source_set_intensity) := nil;
  Pointer(SB_get_number_of_lamp_features) := nil;
  Pointer(SB_get_lamp_features) := nil;
  Pointer(SB_lamp_set_lamp_enable) := nil;
  Pointer(SB_get_number_of_continuous_strobe_features) := nil;
  Pointer(SB_get_continuous_strobe_features) := nil;
  Pointer(SB_continuous_strobe_set_continuous_strobe_enable) := nil;
  Pointer(SB_continuous_strobe_set_continuous_strobe_period_micros) := nil;
  Pointer(SB_get_number_of_eeprom_features) := nil;
  Pointer(SB_get_eeprom_features) := nil;
  Pointer(SB_eeprom_read_slot) := nil;
  Pointer(SB_get_number_of_irrad_cal_features) := nil;
  Pointer(SB_get_irrad_cal_features) := nil;
  Pointer(SB_irrad_calibration_read) := nil;
  Pointer(SB_irrad_calibration_write) := nil;
  Pointer(SB_irrad_calibration_has_collection_area) := nil;
  Pointer(SB_irrad_calibration_read_collection_area) := nil;
  Pointer(SB_irrad_calibration_write_collection_area) := nil;
  Pointer(SB_get_number_of_thermo_electric_features) := nil;
  Pointer(SB_get_thermo_electric_features) := nil;
  Pointer(SB_tec_read_temperature_degrees_C) := nil;
  Pointer(SB_tec_set_temperature_setpoint_degrees_C) := nil;
  Pointer(SB_tec_set_enable) := nil;
  Pointer(SB_get_number_of_nonlinearity_coeffs_features) := nil;
  Pointer(SB_get_nonlinearity_coeffs_features) := nil;
  Pointer(SB_nonlinearity_coeffs_get) := nil;
  Pointer(SB_get_number_of_temperature_features) := nil;
  Pointer(SB_get_temperature_features) := nil;
  Pointer(SB_temperature_count_get) := nil;
  Pointer(SB_temperature_get) := nil;
  Pointer(SB_temperature_get_all) := nil;
  Pointer(SB_get_number_of_spectrum_processing_features) := nil;
  Pointer(SB_get_spectrum_processing_features) := nil;
  Pointer(SB_spectrum_processing_scans_to_average_get) := nil;
  Pointer(SB_spectrum_processing_scans_to_average_set) := nil;
  Pointer(SB_spectrum_processing_boxcar_width_get) := nil;
  Pointer(SB_spectrum_processing_boxcar_width_set) := nil;
  Pointer(SB_get_number_of_revision_features) := nil;
  Pointer(SB_get_revision_features) := nil;
  Pointer(SB_revision_hardware_get) := nil;
  Pointer(SB_revision_firmware_get) := nil;
  Pointer(SB_get_number_of_optical_bench_features) := nil;
  Pointer(SB_get_optical_bench_features) := nil;
  Pointer(SB_optical_bench_get_fiber_diameter_microns) := nil;
  Pointer(SB_optical_bench_get_slit_width_microns) := nil;
  Pointer(SB_optical_bench_get_id) := nil;
  Pointer(SB_optical_bench_get_serial_number) := nil;
  Pointer(SB_optical_bench_get_coating) := nil;
  Pointer(SB_optical_bench_get_filter) := nil;
  Pointer(SB_optical_bench_get_grating) := nil;
  Pointer(SB_get_number_of_stray_light_coeffs_features) := nil;
  Pointer(SB_get_stray_light_coeffs_features) := nil;
  Pointer(SB_stray_light_coeffs_get) := nil;
  Pointer(SB_get_number_of_data_buffer_features) := nil;
  Pointer(SB_get_data_buffer_features) := nil;
  Pointer(SB_data_buffer_clear) := nil;
  Pointer(SB_data_buffer_get_number_of_elements) := nil;
  Pointer(SB_data_buffer_get_buffer_capacity) := nil;
  Pointer(SB_data_buffer_get_buffer_capacity_maximum) := nil;
  Pointer(SB_data_buffer_get_buffer_capacity_minimum) := nil;
  Pointer(SB_data_buffer_set_buffer_capacity) := nil;
  Pointer(SB_get_number_of_acquisition_delay_features) := nil;
  Pointer(SB_get_acquisition_delay_features) := nil;
  Pointer(SB_acquisition_delay_set_delay_microseconds) := nil;
  Pointer(SB_acquisition_delay_get_delay_microseconds) := nil;
  Pointer(SB_acquisition_delay_get_delay_increment_microseconds) := nil;
  Pointer(SB_acquisition_delay_get_delay_maximum_microseconds) := nil;
  Pointer(SB_acquisition_delay_get_delay_minimum_microseconds) := nil;
  Pointer(SB_eeprom_write_slot) := nil;
end;

function BindSymbols: String;
begin
  Result := '';
  Pointer(SB_initialize) := GetSym('initialize', True, Result);
  Pointer(SB_shutdown) := GetSym('shutdown', True, Result);
  Pointer(SB_add_TCPIPv4_device_location) := GetSym('add_TCPIPv4_device_location', False, Result);
  Pointer(SB_add_RS232_device_location) := GetSym('add_RS232_device_location', False, Result);
  Pointer(SB_probe_devices) := GetSym('probe_devices', True, Result);
  Pointer(SB_get_number_of_device_ids) := GetSym('get_number_of_device_ids', True, Result);
  Pointer(SB_get_device_ids) := GetSym('get_device_ids', True, Result);
  Pointer(SB_open_device) := GetSym('open_device', True, Result);
  Pointer(SB_close_device) := GetSym('close_device', True, Result);
  Pointer(SB_get_error_string) := GetSym('get_error_string', True, Result);
  Pointer(SB_get_device_type) := GetSym('get_device_type', True, Result);
  Pointer(SB_get_device_usb_endpoint_primary_out) := GetSym('get_device_usb_endpoint_primary_out', False, Result);
  Pointer(SB_get_device_usb_endpoint_primary_in) := GetSym('get_device_usb_endpoint_primary_in', False, Result);
  Pointer(SB_get_device_usb_endpoint_secondary_out) := GetSym('get_device_usb_endpoint_secondary_out', False, Result);
  Pointer(SB_get_device_usb_endpoint_secondary_in) := GetSym('get_device_usb_endpoint_secondary_in', False, Result);
  Pointer(SB_get_device_usb_endpoint_secondary_in2) := GetSym('get_device_usb_endpoint_secondary_in2', False, Result);
  Pointer(SB_get_number_of_raw_usb_bus_access_features) := GetSym('get_number_of_raw_usb_bus_access_features', False, Result);
  Pointer(SB_get_raw_usb_bus_access_features) := GetSym('get_raw_usb_bus_access_features', False, Result);
  Pointer(SB_raw_usb_bus_access_read) := GetSym('raw_usb_bus_access_read', False, Result);
  Pointer(SB_raw_usb_bus_access_write) := GetSym('raw_usb_bus_access_write', False, Result);
  Pointer(SB_get_number_of_serial_number_features) := GetSym('get_number_of_serial_number_features', False, Result);
  Pointer(SB_get_serial_number_features) := GetSym('get_serial_number_features', False, Result);
  Pointer(SB_get_serial_number) := GetSym('get_serial_number', False, Result);
  Pointer(SB_get_serial_number_maximum_length) := GetSym('get_serial_number_maximum_length', False, Result);
  Pointer(SB_get_number_of_spectrometer_features) := GetSym('get_number_of_spectrometer_features', True, Result);
  Pointer(SB_get_spectrometer_features) := GetSym('get_spectrometer_features', True, Result);
  Pointer(SB_spectrometer_set_trigger_mode) := GetSym('spectrometer_set_trigger_mode', False, Result);
  Pointer(SB_spectrometer_set_integration_time_micros) := GetSym('spectrometer_set_integration_time_micros', True, Result);
  Pointer(SB_spectrometer_get_minimum_integration_time_micros) := GetSym('spectrometer_get_minimum_integration_time_micros', True, Result);
  Pointer(SB_spectrometer_get_maximum_intensity) := GetSym('spectrometer_get_maximum_intensity', True, Result);
  Pointer(SB_spectrometer_get_formatted_spectrum_length) := GetSym('spectrometer_get_formatted_spectrum_length', True, Result);
  Pointer(SB_spectrometer_get_formatted_spectrum) := GetSym('spectrometer_get_formatted_spectrum', True, Result);
  Pointer(SB_spectrometer_get_unformatted_spectrum_length) := GetSym('spectrometer_get_unformatted_spectrum_length', False, Result);
  Pointer(SB_spectrometer_get_unformatted_spectrum) := GetSym('spectrometer_get_unformatted_spectrum', False, Result);
  Pointer(SB_spectrometer_get_wavelengths) := GetSym('spectrometer_get_wavelengths', True, Result);
  Pointer(SB_spectrometer_get_electric_dark_pixel_count) := GetSym('spectrometer_get_electric_dark_pixel_count', True, Result);
  Pointer(SB_spectrometer_get_electric_dark_pixel_indices) := GetSym('spectrometer_get_electric_dark_pixel_indices', True, Result);
  Pointer(SB_get_number_of_pixel_binning_features) := GetSym('get_number_of_pixel_binning_features', False, Result);
  Pointer(SB_get_pixel_binning_features) := GetSym('get_pixel_binning_features', False, Result);
  Pointer(SB_binning_set_pixel_binning_factor) := GetSym('binning_set_pixel_binning_factor', False, Result);
  Pointer(SB_binning_get_pixel_binning_factor) := GetSym('binning_get_pixel_binning_factor', False, Result);
  Pointer(SB_binning_set_default_pixel_binning_factor) := GetSym('binning_set_default_pixel_binning_factor', False, Result);
  Pointer(SB_binning_reset_default_pixel_binning_factor) := GetSym('binning_reset_default_pixel_binning_factor', False, Result);
  Pointer(SB_binning_get_default_pixel_binning_factor) := GetSym('binning_get_default_pixel_binning_factor', False, Result);
  Pointer(SB_binning_get_max_pixel_binning_factor) := GetSym('binning_get_max_pixel_binning_factor', False, Result);
  Pointer(SB_get_number_of_shutter_features) := GetSym('get_number_of_shutter_features', False, Result);
  Pointer(SB_get_shutter_features) := GetSym('get_shutter_features', False, Result);
  Pointer(SB_shutter_set_shutter_open) := GetSym('shutter_set_shutter_open', False, Result);
  Pointer(SB_get_number_of_light_source_features) := GetSym('get_number_of_light_source_features', False, Result);
  Pointer(SB_get_light_source_features) := GetSym('get_light_source_features', False, Result);
  Pointer(SB_light_source_get_count) := GetSym('light_source_get_count', False, Result);
  Pointer(SB_light_source_has_enable) := GetSym('light_source_has_enable', False, Result);
  Pointer(SB_light_source_is_enabled) := GetSym('light_source_is_enabled', False, Result);
  Pointer(SB_light_source_set_enable) := GetSym('light_source_set_enable', False, Result);
  Pointer(SB_light_source_has_variable_intensity) := GetSym('light_source_has_variable_intensity', False, Result);
  Pointer(SB_light_source_get_intensity) := GetSym('light_source_get_intensity', False, Result);
  Pointer(SB_light_source_set_intensity) := GetSym('light_source_set_intensity', False, Result);
  Pointer(SB_get_number_of_lamp_features) := GetSym('get_number_of_lamp_features', False, Result);
  Pointer(SB_get_lamp_features) := GetSym('get_lamp_features', False, Result);
  Pointer(SB_lamp_set_lamp_enable) := GetSym('lamp_set_lamp_enable', False, Result);
  Pointer(SB_get_number_of_continuous_strobe_features) := GetSym('get_number_of_continuous_strobe_features', False, Result);
  Pointer(SB_get_continuous_strobe_features) := GetSym('get_continuous_strobe_features', False, Result);
  Pointer(SB_continuous_strobe_set_continuous_strobe_enable) := GetSym('continuous_strobe_set_continuous_strobe_enable', False, Result);
  Pointer(SB_continuous_strobe_set_continuous_strobe_period_micros) := GetSym('continuous_strobe_set_continuous_strobe_period_micros', False, Result);
  Pointer(SB_get_number_of_eeprom_features) := GetSym('get_number_of_eeprom_features', False, Result);
  Pointer(SB_get_eeprom_features) := GetSym('get_eeprom_features', False, Result);
  Pointer(SB_eeprom_read_slot) := GetSym('eeprom_read_slot', False, Result);
  Pointer(SB_get_number_of_irrad_cal_features) := GetSym('get_number_of_irrad_cal_features', False, Result);
  Pointer(SB_get_irrad_cal_features) := GetSym('get_irrad_cal_features', False, Result);
  Pointer(SB_irrad_calibration_read) := GetSym('irrad_calibration_read', False, Result);
  Pointer(SB_irrad_calibration_write) := GetSym('irrad_calibration_write', False, Result);
  Pointer(SB_irrad_calibration_has_collection_area) := GetSym('irrad_calibration_has_collection_area', False, Result);
  Pointer(SB_irrad_calibration_read_collection_area) := GetSym('irrad_calibration_read_collection_area', False, Result);
  Pointer(SB_irrad_calibration_write_collection_area) := GetSym('irrad_calibration_write_collection_area', False, Result);
  Pointer(SB_get_number_of_thermo_electric_features) := GetSym('get_number_of_thermo_electric_features', False, Result);
  Pointer(SB_get_thermo_electric_features) := GetSym('get_thermo_electric_features', False, Result);
  Pointer(SB_tec_read_temperature_degrees_C) := GetSym('tec_read_temperature_degrees_C', False, Result);
  Pointer(SB_tec_set_temperature_setpoint_degrees_C) := GetSym('tec_set_temperature_setpoint_degrees_C', False, Result);
  Pointer(SB_tec_set_enable) := GetSym('tec_set_enable', False, Result);
  Pointer(SB_get_number_of_nonlinearity_coeffs_features) := GetSym('get_number_of_nonlinearity_coeffs_features', False, Result);
  Pointer(SB_get_nonlinearity_coeffs_features) := GetSym('get_nonlinearity_coeffs_features', False, Result);
  Pointer(SB_nonlinearity_coeffs_get) := GetSym('nonlinearity_coeffs_get', False, Result);
  Pointer(SB_get_number_of_temperature_features) := GetSym('get_number_of_temperature_features', False, Result);
  Pointer(SB_get_temperature_features) := GetSym('get_temperature_features', False, Result);
  Pointer(SB_temperature_count_get) := GetSym('temperature_count_get', False, Result);
  Pointer(SB_temperature_get) := GetSym('temperature_get', False, Result);
  Pointer(SB_temperature_get_all) := GetSym('temperature_get_all', False, Result);
  Pointer(SB_get_number_of_spectrum_processing_features) := GetSym('get_number_of_spectrum_processing_features', False, Result);
  Pointer(SB_get_spectrum_processing_features) := GetSym('get_spectrum_processing_features', False, Result);
  Pointer(SB_spectrum_processing_scans_to_average_get) := GetSym('spectrum_processing_scans_to_average_get', False, Result);
  Pointer(SB_spectrum_processing_scans_to_average_set) := GetSym('spectrum_processing_scans_to_average_set', False, Result);
  Pointer(SB_spectrum_processing_boxcar_width_get) := GetSym('spectrum_processing_boxcar_width_get', False, Result);
  Pointer(SB_spectrum_processing_boxcar_width_set) := GetSym('spectrum_processing_boxcar_width_set', False, Result);
  Pointer(SB_get_number_of_revision_features) := GetSym('get_number_of_revision_features', False, Result);
  Pointer(SB_get_revision_features) := GetSym('get_revision_features', False, Result);
  Pointer(SB_revision_hardware_get) := GetSym('revision_hardware_get', False, Result);
  Pointer(SB_revision_firmware_get) := GetSym('revision_firmware_get', False, Result);
  Pointer(SB_get_number_of_optical_bench_features) := GetSym('get_number_of_optical_bench_features', False, Result);
  Pointer(SB_get_optical_bench_features) := GetSym('get_optical_bench_features', False, Result);
  Pointer(SB_optical_bench_get_fiber_diameter_microns) := GetSym('optical_bench_get_fiber_diameter_microns', False, Result);
  Pointer(SB_optical_bench_get_slit_width_microns) := GetSym('optical_bench_get_slit_width_microns', False, Result);
  Pointer(SB_optical_bench_get_id) := GetSym('optical_bench_get_id', False, Result);
  Pointer(SB_optical_bench_get_serial_number) := GetSym('optical_bench_get_serial_number', False, Result);
  Pointer(SB_optical_bench_get_coating) := GetSym('optical_bench_get_coating', False, Result);
  Pointer(SB_optical_bench_get_filter) := GetSym('optical_bench_get_filter', False, Result);
  Pointer(SB_optical_bench_get_grating) := GetSym('optical_bench_get_grating', False, Result);
  Pointer(SB_get_number_of_stray_light_coeffs_features) := GetSym('get_number_of_stray_light_coeffs_features', False, Result);
  Pointer(SB_get_stray_light_coeffs_features) := GetSym('get_stray_light_coeffs_features', False, Result);
  Pointer(SB_stray_light_coeffs_get) := GetSym('stray_light_coeffs_get', False, Result);
  Pointer(SB_get_number_of_data_buffer_features) := GetSym('get_number_of_data_buffer_features', False, Result);
  Pointer(SB_get_data_buffer_features) := GetSym('get_data_buffer_features', False, Result);
  Pointer(SB_data_buffer_clear) := GetSym('data_buffer_clear', False, Result);
  Pointer(SB_data_buffer_get_number_of_elements) := GetSym('data_buffer_get_number_of_elements', False, Result);
  Pointer(SB_data_buffer_get_buffer_capacity) := GetSym('data_buffer_get_buffer_capacity', False, Result);
  Pointer(SB_data_buffer_get_buffer_capacity_maximum) := GetSym('data_buffer_get_buffer_capacity_maximum', False, Result);
  Pointer(SB_data_buffer_get_buffer_capacity_minimum) := GetSym('data_buffer_get_buffer_capacity_minimum', False, Result);
  Pointer(SB_data_buffer_set_buffer_capacity) := GetSym('data_buffer_set_buffer_capacity', False, Result);
  Pointer(SB_get_number_of_acquisition_delay_features) := GetSym('get_number_of_acquisition_delay_features', False, Result);
  Pointer(SB_get_acquisition_delay_features) := GetSym('get_acquisition_delay_features', False, Result);
  Pointer(SB_acquisition_delay_set_delay_microseconds) := GetSym('acquisition_delay_set_delay_microseconds', False, Result);
  Pointer(SB_acquisition_delay_get_delay_microseconds) := GetSym('acquisition_delay_get_delay_microseconds', False, Result);
  Pointer(SB_acquisition_delay_get_delay_increment_microseconds) := GetSym('acquisition_delay_get_delay_increment_microseconds', False, Result);
  Pointer(SB_acquisition_delay_get_delay_maximum_microseconds) := GetSym('acquisition_delay_get_delay_maximum_microseconds', False, Result);
  Pointer(SB_acquisition_delay_get_delay_minimum_microseconds) := GetSym('acquisition_delay_get_delay_minimum_microseconds', False, Result);
  Pointer(SB_eeprom_write_slot) := GetSym('eeprom_write_slot', False, Result);
end;

procedure AddCandidate(var List: TStringArray; const FileName: String);
begin
  SetLength(List, Length(List) + 1);
  List[High(List)] := FileName;
end;

function CandidateFiles(const ALibPath: String): TStringArray;
var
  ExeDir: String;
begin
  Result := nil;
  if ALibPath <> '' then
  begin
    AddCandidate(Result, ALibPath);
    Exit;
  end;
  ExeDir := ExtractFilePath(ParamStr(0));
  AddCandidate(Result, ExeDir + SeaBreezeLibName);
  {$if defined(darwin)}
  AddCandidate(Result, ExeDir + '../Frameworks/' + SeaBreezeLibName);
  {$elseif not defined(windows)}
  // Debian layout: /usr/bin/<app> with the library in /usr/lib/<app>
  AddCandidate(Result, ExeDir + '../lib/' + ChangeFileExt(ExtractFileName(ParamStr(0)), '') + '/' + SeaBreezeLibName);
  {$endif}
  AddCandidate(Result, SeaBreezeLibName);
end;

function LoadSeaBreeze(const ALibPath: String = ''): Boolean;
var
  FileName, Missing: String;
begin
  if SBLib <> NilHandle then Exit(True);
  SBLoadError := '';
  for FileName in CandidateFiles(ALibPath) do
  begin
    SBLib := LoadLibrary(FileName);
    if SBLib <> NilHandle then
    begin
      SBLibFile := FileName;
      Break;
    end;
    if SBLoadError = '' then SBLoadError := GetLoadErrorStr;
  end;
  if SBLib = NilHandle then
  begin
    SBLoadError := Format('Cannot load %s: %s', [SeaBreezeLibName, SBLoadError]);
    Exit(False);
  end;
  Missing := BindSymbols;
  if Missing <> '' then
  begin
    SBLoadError := Format('%s lacks required functions:%s', [SBLibFile, Missing]);
    UnloadSeaBreeze;
    Exit(False);
  end;
  Result := True;
end;

procedure UnloadSeaBreeze;
begin
  ClearSymbols;
  if SBLib <> NilHandle then FreeLibrary(SBLib);
  SBLib := NilHandle;
  SBLibFile := '';
end;

function SeaBreezeLoaded: Boolean;
begin
  Result := SBLib <> NilHandle;
end;

function SeaBreezeLoadError: String;
begin
  Result := SBLoadError;
end;

function SeaBreezeLibraryFile: String;
begin
  Result := SBLibFile;
end;

function SBErrorText(ErrorCode: cint): String;
begin
  if Assigned(SB_get_error_string) then
    Result := String(SB_get_error_string(ErrorCode))
  else
    Result := Format('error %d', [ErrorCode]);
end;

finalization
  UnloadSeaBreeze;

end.
