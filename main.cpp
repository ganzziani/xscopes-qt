#include "xprotolabinterface.h"
#include <QApplication>
#include <QPalette>
#include <QStyleHints>

// Older versions stored settings under "Gabotronics Xscope/Settings" and
// "Gabotronics Xscope/Theme". Copy them once into the current store.
static void migrateOldSettings() {
    QSettings settings;
    if(settings.value("migratedOldSettings").toBool())
        return;
    QSettings oldSettings("Gabotronics Xscope", "Settings");
    for(const QString &key : oldSettings.allKeys()) {
        if(!settings.contains(key))
            settings.setValue(key, oldSettings.value(key));
    }
    QSettings oldTheme("Gabotronics Xscope", "Theme");
    for(const QString &key : oldTheme.allKeys()) {
        if(!settings.contains("Theme/" + key))
            settings.setValue("Theme/" + key, oldTheme.value(key));
    }
    settings.setValue("migratedOldSettings", true);
}

int main(int argc, char *argv[]) {
    QApplication a(argc, argv);
    // The stylesheets (win-css.qss, mac-css.qss) assume a light palette. Qt 6 follows the
    // system dark mode, which would give white text on the light backgrounds.
    a.styleHints()->setColorScheme(Qt::ColorScheme::Light);
    // Some platform themes hand over a palette of their own and ignore that request (qt6ct or
    // KDE with a dark color scheme on Linux): light text on the stylesheets' light backgrounds,
    // labels unreadable. Then the app sets a light palette of its own (the palette only, not the
    // style; Fusion's standardPalette() would not do: it follows the theme's dark scheme).
    // Windows and macOS follow the request, and their styles' own palettes stay.
#if !defined(Q_OS_WIN) && !defined(Q_OS_MACOS)
    const QPalette palette = a.palette();
    if(palette.color(QPalette::Window).lightness() < 128 ||
            palette.color(QPalette::WindowText).lightness() > palette.color(QPalette::Window).lightness()) {
        QPalette light(QColor(0xef, 0xef, 0xef));     // black text, white bases, from one gray
        light.setColor(QPalette::Highlight, QColor(0x30, 0x8c, 0xc6));
        light.setColor(QPalette::HighlightedText, Qt::white);
        light.setColor(QPalette::Link, QColor(0x00, 0x66, 0xcc));
        a.setPalette(light);
    }
#endif
    // Organization name used for QSettings. Set before any widget is created,
    // since member dialogs (Bootloader, CustomTheme) read settings in their constructors.
    QCoreApplication::setOrganizationName("Gabotronics");
    QCoreApplication::setOrganizationDomain("gabotronics.com");
    QCoreApplication::setApplicationName("XScopes Interface");
#ifdef APP_VERSION_STRING   // from VERSION in the .pro (the CMake build does not set it)
    QCoreApplication::setApplicationVersion(APP_VERSION_STRING);
#endif
    migrateOldSettings();
    XprotolabInterface w;
    QObject::connect(&a, SIGNAL(aboutToQuit()), &w, SLOT(writeAppSettings()));
    QSettings settings;
    if(settings.value("wasMaximized").toBool())
        w.showMaximized();
    else
        w.show();
    return a.exec();
}
