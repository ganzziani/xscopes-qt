#ifndef AWGWAVEFORM_H
#define AWGWAVEFORM_H

#include <QString>
#include <QtGlobal>

// The 256 samples the firmware's BuildWave() (awg.c) builds for one of its built-in AWG
// waveforms: one cycle of the source buffer, the way a custom waveform holds it in the
// device's EEPROM. The duty cycle, amplitude and offset are applied to it afterwards, so
// they are not part of it. type is M 37's waveform byte (M.AWGtype); samples receives the
// signed bytes the device plays. False for the custom waveform (5), which has no built-in
// samples, and for an unknown type.
bool awgWaveformSamples(int type, qint8 *samples);

// Those samples as text that parseCSV() reads back: the signed values, [-127, 127], sixteen
// to a line, which is also what a CSV file opened with Open CSV may hold. Empty when the
// type has no built-in samples.
QString awgWaveformCSV(int type);

#endif // AWGWAVEFORM_H
