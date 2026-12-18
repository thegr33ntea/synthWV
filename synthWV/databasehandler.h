#ifndef DATABASEHANDLER_H
#define DATABASEHANDLER_H

#include <QObject>
#include <QSqlDatabase>
#include <QString>
#include <QUrl>

class DatabaseHandler : public QObject
{
    Q_OBJECT
public:
    explicit DatabaseHandler(const QString &dbPath, QObject *parent = nullptr);
    ~DatabaseHandler() override;

    bool isOpen() const;

    // Callable from QML. Accepts a file:// URL (e.g. musplay.source).
    Q_INVOKABLE bool incrementPlayCount(const QUrl &track);
    Q_INVOKABLE int  playCount(const QUrl &track) const;

private:
    static QString toPath(const QUrl &track);
    bool createTables();

    QString m_connName;
    QSqlDatabase m_db;
};

#endif // DATABASEHANDLER_H