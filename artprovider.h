#ifndef ARTPROVIDER_H
#define ARTPROVIDER_H

#include <QColor>
#include <QImage>
#include <QMutex>
#include <QObject>
#include <QQuickImageProvider>

// --------------------------------------------------
// ART PROVIDER
// Serves the "current track" artwork to QML as image://art/<revision>
// --------------------------------------------------
class ArtProvider : public QQuickImageProvider {
public:
    ArtProvider();

    QImage requestImage(const QString &id,
                        QSize *size,
                        const QSize &requestedSize) override;

    // Replace the artwork that requestImage() hands out.
    void set(const QImage &image);

private:
    QMutex m_mutex;
    QImage m_current;
};


// --------------------------------------------------
// ART HELPER
// QML-facing wrapper: pushes artwork into the provider
// and keeps the average colour used for theming.
// --------------------------------------------------
class ArtHelper : public QObject {
    Q_OBJECT

public:
    explicit ArtHelper(ArtProvider *provider, QObject *parent = nullptr);

    // Returns false if the image is null.
    Q_INVOKABLE bool setImage(const QImage &img);
    Q_INVOKABLE QColor averageColor() const;

private:
    static QColor computeAverageColor(const QImage &img);

    ArtProvider *m_provider;
    QColor m_avg = QColor("#808080");
};

#endif // ARTPROVIDER_H
