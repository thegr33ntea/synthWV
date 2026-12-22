#ifndef SCANNER_H
#define SCANNER_H

#include <QObject>
#include <QString>
#include <QUrl>
#include <QVariantList>

// --------------------------------------------------
// SCANNER
// Walks a music folder with TagLib and hands QML either a flat
// list of tracks (search) or a list of albums (albums_set).
// All the per-file work lives in scanner.cpp.
// --------------------------------------------------
class Scanner : public QObject {
    Q_OBJECT

public:
    explicit Scanner(QObject *parent = nullptr);

    // Flat track list, filtered by space-separated words
    // (matched against artist, title, album and file name).
    Q_INVOKABLE QVariantList search(const QUrl &folder, const QString &text);

    // Tracks grouped into albums, sorted alphabetically.
    Q_INVOKABLE QVariantList albums_set(const QUrl &folder);

    // albums_set() on a worker thread; result arrives via albumsReady().
    Q_INVOKABLE void scanAsync(const QUrl &folder);

    // sorting mode
    Q_INVOKABLE void sortMode(const QString &mode) { m_songSort = mode; }

private:

    QString m_songSort = "title";

signals:
    void albumsReady(const QVariantList &albums);
    void scanProgress(int done, int total, const QString &file);
};

#endif // SCANNER_H
