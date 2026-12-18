#include "databasehandler.h"
#include <QSqlQuery>
#include <QSqlError>
#include <QDebug>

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
    return ok;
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