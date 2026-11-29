#include "awgwaveform.h"

#include <QRandomGenerator>

// The firmware's tables, copied as they are: the built-in waveforms are not computed at
// run time on the device either, so the app shows exactly the samples it plays.

// tbl_sin[] from ffft.S, the first 128 of its entries: 127 * sin(i * pi / 128). Sin()
// (fft.S) indexes the table with the angle's low 7 bits and negates the entry for an angle
// whose bit 7 is set, so the rest of the table is not needed here.
static const qint8 kSin[128] = {
       0,    3,    6,    9,   12,   16,   19,   22,   25,   28,   31,   34,   37,   40,   43,   46,
      49,   51,   54,   57,   60,   63,   65,   68,   71,   73,   76,   78,   81,   83,   85,   88,
      90,   92,   94,   96,   98,  100,  102,  104,  106,  107,  109,  111,  112,  113,  115,  116,
     117,  118,  120,  121,  122,  122,  123,  124,  125,  125,  126,  126,  126,  127,  127,  127,
     127,  127,  127,  127,  126,  126,  126,  125,  125,  124,  123,  122,  122,  121,  120,  118,
     117,  116,  115,  113,  112,  111,  109,  107,  106,  104,  102,  100,   98,   96,   94,   92,
      90,   88,   85,   83,   81,   78,   76,   73,   71,   68,   65,   63,   60,   57,   54,   51,
      49,   46,   43,   40,   37,   34,   31,   28,   25,   22,   19,   16,   12,    9,    6,    3,
};

// Exp[] from data.c ("AWG Exponential"), a half wave of it. BuildWave() reads the table with
// pgm_read_byte_near(), which gives the byte, so the first half of the buffer is the negated
// table (117 down to -127) and the second half the table itself (-117 up to 127).
static const qint8 kExp[128] = {
    -117, -107,  -97,  -87,  -78,  -69,  -61,  -53,  -45,  -38,  -31,  -24,  -18,  -12,   -6,    0,
       5,   11,   16,   20,   25,   29,   33,   37,   41,   45,   49,   52,   55,   58,   61,   64,
      67,   69,   72,   74,   76,   79,   81,   83,   85,   87,   88,   90,   92,   93,   95,   96,
      97,   99,  100,  101,  102,  103,  104,  105,  106,  107,  108,  109,  110,  111,  111,  112,
     113,  113,  114,  115,  115,  116,  116,  117,  117,  118,  118,  118,  119,  119,  120,  120,
     120,  121,  121,  121,  122,  122,  122,  122,  123,  123,  123,  123,  123,  124,  124,  124,
     124,  124,  124,  125,  125,  125,  125,  125,  125,  125,  126,  126,  126,  126,  126,  126,
     126,  126,  126,  126,  126,  126,  127,  127,  127,  127,  127,  127,  127,  127,  127,  127,
};

// BuildWave()'s case 0: a linear congruential generator seeded from TCD1.CNT, so the device
// plays a different sequence every time the noise waveform is selected. The app seeds it from
// its own random source, which shows the same kind of data.
static void buildNoise(qint8 *samples) {
    quint16 seed = (quint16)QRandomGenerator::global()->generate();
    for(int i = 0; i < 256; i++) {
        seed = (quint16)(25173 * seed + 1);
        // hibyte(seed). The device plays -128 too, but a custom waveform holds [-127, 127]
        // (parseCSV() maps 128 to 129), so the example stays in the range the box takes.
        samples[i] = (qint8)qBound(-127, (int)(qint8)(seed >> 8), 127);
    }
}

bool awgWaveformSamples(int type, qint8 *samples) {
    switch(type) {
    case 0:     // Noise
        buildNoise(samples);
        return true;
    case 1:     // Sine: Sin(i + 64), a cosine that starts at its peak
        for(int i = 0; i < 256; i++) {
            const int angle = (i + 64) & 0xFF;      // Sin() takes the angle as a byte
            const qint8 value = kSin[angle & 0x7F];
            samples[i] = (angle & 0x80) ? (qint8)-value : value;
        }
        return true;
    case 2:     // Square
        for(int i = 0; i < 256; i++)
            samples[i] = i < 128 ? -127 : 127;
        return true;
    case 3:     // Triangle: down from 127 to -127, then back up
        for(int i = 0; i < 256; i++)
            samples[i] = (qint8)(i < 128 ? 127 - (i << 1) : -127 + ((i - 128) << 1));
        return true;
    case 4:     // Exponential
        for(int i = 0; i < 256; i++)
            samples[i] = i < 128 ? (qint8)-kExp[i] : kExp[i - 128];
        return true;
    }
    return false;   // the custom waveform (5): the device plays its EEPROM buffer
}

QString awgWaveformCSV(int type) {
    qint8 samples[256];
    if(!awgWaveformSamples(type, samples))
        return QString();
    QString csv;
    csv.reserve(1 + 256 * 6);
    for(int i = 0; i < 256; i++) {
        if(i > 0)
            csv += (i % 16) ? QStringLiteral(", ") : QStringLiteral(",\n");
        csv += QString::number(samples[i]);
    }
    csv += QLatin1Char('\n');
    return csv;
}
