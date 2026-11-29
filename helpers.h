#ifndef HELPERS_H
#define HELPERS_H

#include "qcustomplot.h"

#include <QLabel>
#include <QPainter>
#include <QStyle>

// The small widget and plot-item classes the interface needs beyond what Qt and QCustomPlot
// give, one place for all of them, because the .ui's custom widgets name one header each.
// They are the .ui's custom widget classes (FittedLabel, ScaledPixmapLabel, ShrinkableLabel)
// and the QCustomPlot items the plot builds in code (MarkerPixmap, PersistenceItem).

/********* Labels **********/

// A QLabel that draws its text with a smaller font when the text does not fit
// the label's width (the meter's frequency readings). The widget's own font,
// from the .ui, is the maximum and is never changed. Plain single-line text only.
class FittedLabel : public QLabel {
public:
    using QLabel::QLabel;

protected:
    void paintEvent(QPaintEvent *) override {
        QPainter p(this);
        const QRect r = contentsRect().adjusted(2, 0, -2, 0);   // slack for rounding and hinting
        QFont f = font();
        const int w = QFontMetrics(f).horizontalAdvance(text());
        if(w > r.width() && r.width() > 0)
            f.setPointSizeF(f.pointSizeF() * r.width() / w);
        p.setFont(f);
        style()->drawItemText(&p, r, alignment(), palette(), isEnabled(), text(), foregroundRole());
    }
};

// A QLabel that draws the pixmap it holds (the one the .ui gives it) scaled down to fit the
// label, keeping the picture's aspect ratio, where QLabel clips it at the label's size. A
// picture that does fit is drawn at its own size, never stretched. The label's alignment
// places it (the About tab's product pictures are centered).
//
// The label's size hint is the picture at the maximum size the .ui gives it, and it has no
// minimum: a QLabel asks for the pixmap's full size, which in a column of pictures (the About
// tab) would never fit the window - the pictures would be clipped, not scaled.
class ScaledPixmapLabel : public QLabel {
public:
    using QLabel::QLabel;

    QSize sizeHint() const override {
        const QPixmap source = pixmap();
        if(source.isNull())
            return QLabel::sizeHint();
        const QSize picture = source.deviceIndependentSize().toSize();
        QSize hint = picture;
        const QSize cap = maximumSize();
        if(hint.width() > cap.width() || hint.height() > cap.height())
            hint = hint.scaled(cap, Qt::KeepAspectRatio);
        return hint + (QLabel::sizeHint() - picture);   // the frame and margins QLabel adds
    }

    QSize minimumSizeHint() const override { return QSize(0, 0); }

protected:
    void paintEvent(QPaintEvent *event) override {
        const QPixmap source = pixmap();
        if(source.isNull()) {
            QLabel::paintEvent(event);
            return;
        }
        const QRect area = contentsRect();
        const QSize size = source.deviceIndependentSize().toSize();
        const QSize target = size.width() > area.width() || size.height() > area.height()
                ? size.scaled(area.size(), Qt::KeepAspectRatio) : size;
        QPixmap shown = source;
        if(target != size) {
            // Scaled in physical pixels, so that the picture stays sharp at 150% and up
            const qreal dpr = devicePixelRatioF();
            shown = source.scaled(target * dpr, Qt::KeepAspectRatio, Qt::SmoothTransformation);
            shown.setDevicePixelRatio(dpr);
        }
        QPainter p(this);
        p.drawPixmap(style()->alignedRect(layoutDirection(), alignment(), target, area), shown);
    }
};

// A QLabel whose text does not ask for room: its minimum width is 0, so it never keeps its
// row (and the window around it) from getting narrower, while its size hint is still the
// text's width, so a row with room lays it out as a plain QLabel would. A text wider than the
// label is clipped.
//
// The scale labels under the plot need this: applyScaleLabels() changes their text to a
// shorter one when the plot is narrow, and as a minimum the longer text made the window stop
// at that width. The window's minimum is taken in when a resize starts, so the shorter text
// only helped the *next* drag of the window's edge, never the one that found out it was needed.
class ShrinkableLabel : public QLabel {
public:
    using QLabel::QLabel;

    QSize minimumSizeHint() const override {
        QSize minimum = QLabel::minimumSizeHint();
        minimum.setWidth(0);
        return minimum;
    }
};

/********* QCustomPlot items **********/

// A pixmap item whose hotspot, instead of its top left corner, sits on topLeft's position.
// The hotspot is the pixel the marker points with: the tip of a zero marker, the dashed row of a
// trigger icon. Anchors and hit tests move with the pixmap, so lines attached to an anchor follow.
// Replaces the moveX/moveY patch the old bundled QCustomPlot had.
class MarkerPixmap : public QCPItemPixmap {
public:
    explicit MarkerPixmap(QCustomPlot *parentPlot) : QCPItemPixmap(parentPlot) {}

    void setHotspot(const QPoint &hotspot) { mHotspot = hotspot; }
    QPoint hotspot() const { return mHotspot; }

    double selectTest(const QPointF &pos, bool onlySelectable, QVariant *details = nullptr) const override {
        return QCPItemPixmap::selectTest(pos + mHotspot, onlySelectable, details);
    }

protected:
    void draw(QCPPainter *painter) override {
        painter->translate(-mHotspot);
        QCPItemPixmap::draw(painter);
        painter->translate(mHotspot);
    }
    QPointF anchorPixelPosition(int anchorId) const override {
        return QCPItemPixmap::anchorPixelPosition(anchorId) - mHotspot;
    }

private:
    QPoint mHotspot;
};

// A QCustomPlot item that draws an axis-rect-sized image directly. It is used for Infinite
// Persistence: each new frame is painted into the image and the image is never cleared, so old
// traces stay on screen without keeping an unbounded list of samples or graph copies.
class PersistenceItem : public QCPAbstractItem {
public:
    explicit PersistenceItem(QCustomPlot *parentPlot) : QCPAbstractItem(parentPlot) {
        setSelectable(false);
    }

    // Image is in device pixels and has its devicePixelRatio set to match the plot.
    QImage image;

    double selectTest(const QPointF &, bool, QVariant *) const override {
        return -1;
    }

protected:
    void draw(QCPPainter *painter) override {
        if(image.isNull())
            return;
        const QRect rect = clipRect();
        if(!rect.isEmpty())
            painter->drawImage(rect.topLeft(), image);
    }
};

#endif // HELPERS_H
