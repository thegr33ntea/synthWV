#ifndef DATABASEHANDLER_H
#define DATABASEHANDLER_H

#include <QObject>
#include <QSqlDatabase>
#include <QString>
#include <QUrl>
#include <QVariantList>

class DatabaseHandler : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int revision READ revision NOTIFY revisionChanged)
    Q_PROPERTY(int favouritesRevision READ favouritesRevision NOTIFY favouritesChanged)


    Q_PROPERTY(QVariantList playlists
                   READ playlists
                       NOTIFY pListChanged)

public:
    explicit DatabaseHandler(const QString &dbPath, QObject *parent = nullptr);
    ~DatabaseHandler() override;
    int revision() const { return m_revision; }

    bool isOpen() const;
    Q_INVOKABLE void openFileLocation(const QUrl &track) const;

    // Callable from QML. Accepts a file:// URL (e.g. musplay.source).
    Q_INVOKABLE bool incrementPlayCount(const QUrl &track);
    Q_INVOKABLE int  playCount(const QUrl &track) const;

    // favourites
    int favouritesRevision() const { return m_favRevision; }
    Q_INVOKABLE bool setFavourite(const QUrl &track, bool favourite);
    Q_INVOKABLE bool isFavourite(const QUrl &track) const;
    Q_INVOKABLE QVariantList favouriteUrls() const;

    // playlist
    QVariantList playlists() const;

    Q_INVOKABLE bool setPListImage(int id, const QUrl &image);
    Q_INVOKABLE bool createPlaylist(const QString &name, const QUrl &image = QUrl());
    Q_INVOKABLE bool deletePlaylist(int playlistId);


    Q_INVOKABLE bool addTrackToPlaylist(
        int playlistId,
        const QUrl &track
        );


    Q_INVOKABLE bool removeTrackFromPlaylist(
        int playlistId,
        const QUrl &track
        );

    Q_INVOKABLE QVariantList playlistTracks(
        int playlistId
        ) const;

signals:

    void revisionChanged();
    void favouritesChanged();
    void pListChanged();

private:
    static QString toPath(const QUrl &track);
    bool createTables();

    QString m_connName;
    QSqlDatabase m_db;
    int m_revision = 0;
    int m_favRevision = 0;

};

#endif // DATABASEHANDLER_H