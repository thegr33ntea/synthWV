#include "databasehandler.h"
#include <QSqlQuery>
#include <QSqlError>
#include <QDebug>
#include <QDir>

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
    pragma.exec("PRAGMA journal_mode=WAL");
    pragma.exec("PRAGMA synchronous=NORMAL");
    createTables();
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
    const bool ok = q.exec(
        "CREATE TABLE IF NOT EXISTS tracks ("
        "  id          INTEGER PRIMARY KEY AUTOINCREMENT,"
        "  path        TEXT NOT NULL UNIQUE,"
        "  play_count  INTEGER NOT NULL DEFAULT 0,"
        "  last_played TEXT"
        ")");
    if (!ok)
        qWarning() << "Create table failed:" << q.lastError().text();

    // favourites
    const bool favsOk = q.exec(
        "CREATE TABLE IF NOT EXISTS favourites ("
        "  path     TEXT PRIMARY KEY,"
        "  added_at TEXT NOT NULL DEFAULT (datetime('now'))"
        ")");
    if (!favsOk)
        qWarning() << "Create favourites table failed:" << q.lastError().text();

    return ok && favsOk;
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