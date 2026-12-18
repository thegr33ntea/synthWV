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

public:
    explicit DatabaseHandler(const QString &dbPath, QObject *parent = nullptr);
    ~DatabaseHandler() override;
    int revision() const { return m_revision; }

    bool isOpen() const;

    // Callable from QML. Accepts a file:// URL (e.g. musplay.source).
    Q_INVOKABLE bool incrementPlayCount(const QUrl &track);
    Q_INVOKABLE int  playCount(const QUrl &track) const;

    // favourites
    int favouritesRevision() const { return m_favRevision; }
    Q_INVOKABLE bool setFavourite(const QUrl &track, bool favourite);
    Q_INVOKABLE bool isFavourite(const QUrl &track) const;
    Q_INVOKABLE QVariantList favouriteUrls() const;

signals:

    void revisionChanged();
    void favouritesChanged();

private:
    static QString toPath(const QUrl &track);
    bool createTables();

    QString m_connName;
    QSqlDatabase m_db;
    int m_revision = 0;
    int m_favRevision = 0;
};

#endif // DATABASEHANDLER_H