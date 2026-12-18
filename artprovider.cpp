#include "artprovider.h"

#include <QMutexLocker>

// --------------------------------------------------
// ART PROVIDER
// --------------------------------------------------

ArtProvider::ArtProvider()
    : QQuickImageProvider(QQuickImageProvider::Image)
{
}

QImage ArtProvider::requestImage(const QString &, QSize *size, const QSize &requestedSize)
{
    QMutexLocker locker(&m_mutex);

    QImage img = m_current;

    if (size)
        *size = img.size();

    if (!img.isNull() && requestedSize.isValid()) {
        img = img.scaled(requestedSize,
                         Qt::KeepAspectRatio,
                         Qt::SmoothTransformation);
    }

    return img;
}

void ArtProvider::set(const QImage &image)
{
    QMutexLocker locker(&m_mutex);
    m_current = image;
}


// --------------------------------------------------
// ART HELPER
// --------------------------------------------------

ArtHelper::ArtHelper(ArtProvider *provider, QObject *parent)
    : QObject(parent)
    , m_provider(provider)
{
}

bool ArtHelper::setImage(const QImage &img)
{
    m_provider->set(img);

    if (img.isNull())
        return false;

    m_avg = computeAverageColor(img);
    return true;
}

QColor ArtHelper::averageColor() const
{
    return m_avg;
}

// Shrinks the image to 16x16 and averages every pixel.
QColor ArtHelper::computeAverageColor(const QImage &img)
{
    const QImage s = img.scaled(16, 16,
                                Qt::IgnoreAspectRatio,
                                Qt::SmoothTransformation)
                         .convertToFormat(QImage::Format_RGB32);

    qint64 r = 0;
    qint64 g = 0;
    qint64 b = 0;

    for (int y = 0; y < 16; ++y) {
        for (int x = 0; x < 16; ++x) {
            const QColor c = s.pixelColor(x, y);
            r += c.red();
            g += c.green();
            b += c.blue();
        }
    }

    return QColor(r / 256, g / 256, b / 256);
}
