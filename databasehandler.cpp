#include "databasehandler.h"
#include <QSqlQuery>
#include <QSqlError>
#include <QDebug>
#include <QDir>
#include <QVariantMap>
#include <QDesktopServices>
#include <QFileInfo>

DatabaseHandler::DatabaseHandler(const QString &dbPath, QObject *parent)
    : QObject(parent)
    , m_connName("synthwv_" + dbPath)
{
    m_db = QSqlDatabase::addDatabase("QSQLITE", m_connName);
    m_db.setDatabaseName(dbPath);

    if (!m_db.open()) {
        qWarning() << "DB open failed:" << m_db.lastError().text();
        return;
    }

    QSqlQuery pragma(m_db);
    pragma.exec("PRAGMA foreign_keys = ON");
    pragma.exec("PRAGMA journal_mode=WAL");
    pragma.exec("PRAGMA synchronous=NORMAL");
    if (!createTables())
        qWarning() << "CRITICAL: Database table creation failed.";
}

DatabaseHandler::~DatabaseHandler()
{
    if (m_db.isOpen())
        m_db.close();
    m_db = QSqlDatabase();                       // drop handle before removing
    QSqlDatabase::removeDatabase(m_connName);
}

bool DatabaseHandler::isOpen() const { return m_db.isOpen(); }

QString DatabaseHandler::toPath(const QUrl &track)
{
    return track.isLocalFile() ? track.toLocalFile() : track.toString();
}


bool DatabaseHandler::createTables()
{
    QSqlQuery q(m_db);
    q.exec("ALTER TABLE playlists ADD COLUMN image TEXT NOT NULL DEFAULT ''");

    // tracks, handles the play count
    const bool ok = q.exec(
        "CREATE TABLE IF NOT EXISTS tracks ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT,"
        "path TEXT NOT NULL UNIQUE,"
        "play_count INTEGER NOT NULL DEFAULT 0,"
        "last_played TEXT"
        ")"
        );

    if (!ok)
        qWarning() << "Create tracks failed:"
                   << q.lastError().text();

    // tracks the favourites
    const bool favsOk = q.exec(
        "CREATE TABLE IF NOT EXISTS favourites ("
        "path TEXT PRIMARY KEY,"
        "added_at TEXT NOT NULL DEFAULT (datetime('now'))"
        ")"
        );

    if (!favsOk)
        qWarning() << "Create favourites failed:"
                   << q.lastError().text();

    // Playlists
    const bool pListOK = q.exec(
        "CREATE TABLE IF NOT EXISTS playlists ("
        "id INTEGER PRIMARY KEY AUTOINCREMENT,"
        "name TEXT NOT NULL,"
        "image TEXT NOT NULL DEFAULT '',"
        "created_at TEXT NOT NULL DEFAULT (datetime('now'))"
        ")"
        );

    if (!pListOK)
        qWarning() << "Create playlists failed:"
                   << q.lastError().text();

    // Playlist tracks
    const bool pListTracksOK = q.exec(
        "CREATE TABLE IF NOT EXISTS playlist_tracks ("
        "playlist_id INTEGER NOT NULL,"
        "track_path TEXT NOT NULL,"
        "position INTEGER NOT NULL DEFAULT 0,"
        "PRIMARY KEY (playlist_id, track_path),"
        "FOREIGN KEY (playlist_id) REFERENCES playlists(id)"
        " ON DELETE CASCADE"
        ")"
        );

    if (!pListTracksOK)
        qWarning() << "Create playlist_tracks failed:"
                   << q.lastError().text();

    return ok && favsOk && pListOK && pListTracksOK;

}

bool DatabaseHandler::setPListImage(int id, const QUrl &image)
{
    QSqlQuery q(m_db);

    q.prepare("UPDATE playlists SET image = ? WHERE id = ?");
    q.addBindValue(image.toString());
    q.addBindValue(id);
    if (!q.exec())
        return false;

    emit pListChanged();
    return true;
}

bool DatabaseHandler::incrementPlayCount(const QUrl &track)
{
    if (!m_db.isOpen()) return false;

    QSqlQuery q(m_db);
    q.prepare(
        "INSERT INTO tracks (path, play_count, last_played) "
        "VALUES (:path, 1, datetime('now')) "
        "ON CONFLICT(path) DO UPDATE SET "
        "  play_count  = play_count + 1,"
        "  last_played = datetime('now')");
    q.bindValue(":path", toPath(track));

    if (!q.exec()) {
        qWarning() << "Increment failed:" << q.lastError().text();
        return false;
    }

    ++m_revision;
    emit revisionChanged();

    return true;
}

int DatabaseHandler::playCount(const QUrl &track) const
{
    if (!m_db.isOpen()) return 0;

    QSqlQuery q(m_db);
    q.prepare("SELECT play_count FROM tracks WHERE path = :path");
    q.bindValue(":path", toPath(track));
    if (q.exec() && q.next())
        return q.value(0).toInt();
    return 0;
}

// for handling favourites
bool DatabaseHandler::setFavourite(const QUrl &track, bool favourite)
{
    if (!m_db.isOpen()) return false;

    QSqlQuery q(m_db);
    q.prepare(favourite
                  ? "INSERT OR IGNORE INTO favourites (path) VALUES (:path)"
                  : "DELETE FROM favourites WHERE path = :path");
    q.bindValue(":path", toPath(track));

    if (!q.exec()) {
        qWarning() << "Set favourite failed:" << q.lastError().text();
        return false;
    }

    ++m_favRevision;
    emit favouritesChanged();
    return true;
}
bool DatabaseHandler::isFavourite(const QUrl &track) const
{
    if (!m_db.isOpen()) return false;

    QSqlQuery q(m_db);
    q.prepare("SELECT 1 FROM favourites WHERE path = :path");
    q.bindValue(":path", toPath(track));

    return q.exec() && q.next();
}


bool DatabaseHandler::deletePlaylist(int playlistId)
{
    if (!m_db.isOpen())
        return false;

    QSqlQuery q(m_db);
    q.prepare("DELETE FROM playlists WHERE id = :id");
    q.bindValue(":id", playlistId);

    if (!q.exec()) {
        qWarning() << "Delete playlist failed:"
                   << q.lastError().text();
        return false;
    }


    if (q.numRowsAffected() > 0)
        emit pListChanged();
    return true;
}


bool DatabaseHandler::removeTrackFromPlaylist(
    int playlistId,
    const QUrl &track)
{
    if (!m_db.isOpen())
        return false;

    QSqlQuery q(m_db);
    q.prepare(
        "DELETE FROM playlist_tracks "
        "WHERE playlist_id = :id AND track_path = :path"
        );

    q.bindValue(":id", playlistId);
    q.bindValue(":path", toPath(track));

    if (!q.exec()) {
        qWarning() << "Remove track failed:"
                   << q.lastError().text();
        return false;
    }

    if (q.numRowsAffected() > 0)
        emit pListChanged();

    return true;
}


QVariantList DatabaseHandler::playlistTracks(int playlistId) const
{
    QVariantList urls;

    if (!m_db.isOpen())
        return urls;

    QSqlQuery q(m_db);
    q.prepare(
        "SELECT track_path FROM playlist_tracks "
        "WHERE playlist_id = :id "
        "ORDER BY position ASC, ROWID ASC"
        );

    q.bindValue(":id", playlistId);

    if (!q.exec()) {
        qWarning() << "Load playlist tracks failed:"
                   << q.lastError().text();
        return urls;
    }

    while (q.next()) {
        const QString path = q.value(0).toString();

        urls << (QDir::isAbsolutePath(path)
                     ? QUrl::fromLocalFile(path)
                     : QUrl(path));
    }

    return urls;
}


QVariantList DatabaseHandler::playlists() const
{
    QVariantList result;

    if (!m_db.isOpen())
        return result;

    QSqlQuery q(m_db);

    q.prepare(
        "SELECT p.id, p.name, p.image, "
        "COUNT(pt.track_path) AS track_count "
        "FROM playlists p "
        "LEFT JOIN playlist_tracks pt "
        "ON p.id = pt.playlist_id "
        "GROUP BY p.id "
        "ORDER BY p.created_at DESC"
        );

    if (!q.exec()) {
        qWarning() << "Load playlists failed:"
                   << q.lastError().text();
        return result;
    }

    while (q.next()) {
        QVariantMap playlist;

        playlist["id"] = q.value("id");
        playlist["name"] = q.value("name");
        playlist["cover"] = q.value("image");
        playlist["trackCount"] = q.value("track_count");

        result << playlist;
    }

    return result;
}


bool DatabaseHandler::createPlaylist(const QString &name, const QUrl &image)
{
    if (!m_db.isOpen())
        return false;

    const QString cleanName = name.trimmed();

    if (cleanName.isEmpty())
        return false;

    QSqlQuery q(m_db);

    q.prepare(
        "INSERT INTO playlists (name, image) "
        "VALUES (:name, COALESCE(:image, ''))"
        );

    q.bindValue(":name", cleanName);
    q.bindValue(":image", image.toString());

    if (!q.exec()) {
        qWarning() << "Create playlist failed:"
                   << q.lastError().text();
        return false;
    }

    if (q.numRowsAffected() > 0)
    emit pListChanged();

    return true;
}


bool DatabaseHandler::addTrackToPlaylist(
    int playlistId,
    const QUrl &track)
{
    if (!m_db.isOpen())
        return false;

    QSqlQuery q(m_db);

    q.prepare(
        "INSERT OR IGNORE INTO playlist_tracks "
        "(playlist_id, track_path, position) "
        "VALUES ("
        "    :id, "
        "    :path, "
        "    COALESCE(("
        "        SELECT MAX(position) + 1 "
        "        FROM playlist_tracks "
        "        WHERE playlist_id = :id"
        "    ), 0)"
        ")"
        );

    q.bindValue(":id", playlistId);
    q.bindValue(":path", toPath(track));

    if (!q.exec()) {
        qWarning() << "Add track failed:"
                   << q.lastError().text();
        return false;
    }
    if (q.numRowsAffected() > 0)
    emit pListChanged();

    return true;
}


QVariantList DatabaseHandler::favouriteUrls() const
{
    QVariantList urls;
    if (!m_db.isOpen()) return urls;

    QSqlQuery q(m_db);
    if (!q.exec("SELECT path FROM favourites ORDER BY added_at")) {
        qWarning() << "Load favourites failed:" << q.lastError().text();
        return urls;
    }

    while (q.next()) {
        const QString path = q.value(0).toString();
        urls << (QDir::isAbsolutePath(path) ? QUrl::fromLocalFile(path)
                                            : QUrl(path));
    }
    return urls;
}

void DatabaseHandler::openFileLocation(const QUrl &track) const
{
    const QFileInfo fi(track.toLocalFile());

    if (!QDesktopServices::openUrl(QUrl::fromLocalFile(fi.absolutePath())))
        qWarning() << "Seems like I can't open your folder." << fi.absolutePath();
}