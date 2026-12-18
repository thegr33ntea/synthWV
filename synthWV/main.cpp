
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickImageProvider>
#include <QImage>
#include <QColor>
#include <QLockFile>
#include <QFileInfo>
#include <QUrl>
#include <QVariantMap>
#include <QVariantList>
#include <QDirIterator>
#include <QDir>
#include <QMutex>
#include <QMutexLocker>
#include <QMap>
#include <QFile>
#include <QStandardPaths>
#include <QSettings>
#include <algorithm>
#include <QtConcurrent>
#include <QFutureWatcher>

// TAGLIB
#include <taglib/fileref.h>
#include <taglib/tag.h>
#include <taglib/tfile.h>
#include <taglib/tpropertymap.h>
#include <taglib/audioproperties.h>

// external ehaders
#include "databasehandler.h"

// --------------------------------------------------
// ART PROVIDER
// --------------------------------------------------

class ArtProvider : public QQuickImageProvider {

public:

    ArtProvider()
        : QQuickImageProvider(QQuickImageProvider::Image) {}

    QImage requestImage(
        const QString &,
        QSize *size,
        const QSize &req
        ) override {

        QMutexLocker l(&m);

        QImage img = current;

        if (size)
            *size = img.size();

        if (!img.isNull() && req.isValid()) {

            img = img.scaled(
                req,
                Qt::KeepAspectRatio,
                Qt::SmoothTransformation
                );
        }

        return img;
    }

    void set(const QImage &i) {

        QMutexLocker l(&m);
        current = i;
    }

private:

    QMutex m;
    QImage current;
};


// --------------------------------------------------
// ART HELPER
// --------------------------------------------------

class ArtHelper : public QObject {

    Q_OBJECT

public:

    explicit ArtHelper(ArtProvider *p)
        : prov(p) {}

    Q_INVOKABLE bool setImage(const QImage &img) {

        prov->set(img);

        if (img.isNull())
            return false;

        QImage s = img.scaled(
                          16,
                          16,
                          Qt::IgnoreAspectRatio,
                          Qt::SmoothTransformation
                          ).convertToFormat(QImage::Format_RGB32);

        qint64 r = 0;
        qint64 g = 0;
        qint64 b = 0;

        for (int y = 0; y < 16; ++y) {

            for (int x = 0; x < 16; ++x) {

                QColor c = s.pixelColor(x, y);

                r += c.red();
                g += c.green();
                b += c.blue();
            }
        }

        avg = QColor(
            r / 256,
            g / 256,
            b / 256
            );

        return true;
    }

    Q_INVOKABLE QColor averageColor() const {

        return avg;
    }

private:

    ArtProvider *prov;

    QColor avg = QColor("#808080");
};


// --------------------------------------------------
// SCANNER
// --------------------------------------------------

class Scanner : public QObject {

    Q_OBJECT

public:

    // ----------------------------------------------
    // SEARCH MUSIC FILES
    // ----------------------------------------------


    Q_INVOKABLE QVariantList search(
        const QUrl &folder,
        const QString &text
        ) {

        QVariantList out;

        QDirIterator it(
            folder.toLocalFile(),
            {
                "*.wav", "*.flac", "*.mp3", "*.m4a",
                "*.ogg", "*.aiff",  "*.ogx", "*.oga", "*.aif", "*.opus", "*.wma"
            },
            QDir::Files,
            QDirIterator::Subdirectories
            );

        const QStringList titlewords =
            text.split(' ', Qt::SkipEmptyParts);

        // Count files ONCE, not for every iteration
        int total = 0;

        {
            QDirIterator counter(
                folder.toLocalFile(),
                {
                    "*.wav", "*.flac", "*.mp3", "*.m4a",
                    "*.ogg", "*.aiff", "*.aif", "*.opus", "*.wma"
                },
                QDir::Files,
                QDirIterator::Subdirectories
                );

            while (counter.hasNext()) {
                counter.next();
                ++total;
            }
        }

        int done = 0;

        while (it.hasNext()) {

            QFileInfo fi(it.next());
            ++done;

            if (done % 5 == 0 || done == total) {
                emit scanProgress(
                    done,
                    total,
                    fi.completeBaseName()
                    );
            }

            // ----------------------------------
            // READ TAGLIB METADATA
            // ----------------------------------

            TagLib::FileRef f(
                QFile::encodeName(
                    fi.absoluteFilePath()
                    ).constData()
                );

            QString artist = "Unknown Artist";
            QString title = fi.completeBaseName();
            QString album = "[Unknown album]";

            if (!f.isNull() && f.tag()) {

                QString a = QString::fromUtf8(
                    f.tag()->artist().toCString(true)
                    );

                QString t = QString::fromUtf8(
                    f.tag()->title().toCString(true)
                    );

                QString al = QString::fromUtf8(
                    f.tag()->album().toCString(true)
                    );

                if (!a.isEmpty())
                    artist = a;

                if (!t.isEmpty())
                    title = t;

                if (!al.isEmpty())
                    album = al;
            }

            // ----------------------------------
            // SEARCH ARTIST, TITLE AND ALBUM
            // ----------------------------------

            QString searchable =
                artist + " " +
                title + " " +
                album + " " +
                fi.completeBaseName();

            bool matchpositive = true;

            for (const QString &word : titlewords) {

                if (!searchable.contains(
                        word,
                        Qt::CaseInsensitive
                        )) {

                    matchpositive = false;
                    break;
                }
            }

            if (!matchpositive)
                continue;

            // ----------------------------------
            // CREATE RESULT
            // ----------------------------------

            QVariantMap m;

            m["fileUrl"] =
                QUrl::fromLocalFile(fi.absoluteFilePath());

            m["fileBaseName"] = fi.completeBaseName();
            m["folderName"] = fi.dir().dirName();

            m["artist"] = artist;
            m["title"] = title;
            m["album"] = album;

            if (f.audioProperties()) {
                m["duration"] =
                    f.audioProperties()->lengthInMilliseconds();
            }

            out << m;
        }

        return out;
    }

    // ----------------------------------------------
    // ALBUM COLLECTION
    // ----------------------------------------------

    Q_INVOKABLE QVariantList albums_set(
        const QUrl &folder
        ) {

        QMap<QString, QVariantMap> groups;

        QDirIterator it(
            folder.toLocalFile(),
            {
                "*.wav",
                "*.flac",
                "*.mp3",
                "*.m4a",
                "*.ogg",
                "*.aiff",
                "*.aif",
                "*.opus",
                "*.wma"
            },
            QDir::Files,
            QDirIterator::Subdirectories
            );

        while (it.hasNext()) {

            QFileInfo fi(it.next());

            TagLib::FileRef f(
                QFile::encodeName(
                    fi.absoluteFilePath()
                    ).constData()
                );

            if (f.isNull() || !f.tag())
                continue;


            // --------------------------------------
            // READ METADATA
            // --------------------------------------

            QString artist =
                QString::fromUtf8(
                    f.tag()->artist().toCString(true)
                    );

            QString album =
                QString::fromUtf8(
                    f.tag()->album().toCString(true)
                    );

            QString album_artist = artist;


            // --------------------------------------
            // ALBUM ARTIST PROPERTY
            // --------------------------------------

            TagLib::PropertyMap properties =
                f.file()->properties();

            if (
                properties.contains("ALBUMARTIST") &&
                !properties["ALBUMARTIST"].isEmpty()
                ) {

                album_artist =
                    QString::fromUtf8(
                        properties["ALBUMARTIST"]
                            .front()
                            .toCString(true)
                        );
            }

            int disc = 0;
            if (properties.contains("DISCNUMBER") && !properties["DISCNUMBER"].isEmpty()) {
                disc = QString::fromUtf8(
                           properties["DISCNUMBER"].front().toCString(true)
                           ).split('/').first().toInt();   // handles "1/2"
            }


            // --------------------------------------
            // UNKNOWN METADATA
            // --------------------------------------

            if (album.isEmpty()) {

                album = "[Unknown album]";
            }

            if (album_artist.isEmpty()) {

                album_artist = "Unknown Artist";
            }


            // --------------------------------------
            // ALBUM GROUP KEY & TRACK ENTRY
            // --------------------------------------

            QString key =
                album_artist + " - " + album;

            QVariantMap track;
            track["fileUrl"] = QUrl::fromLocalFile(fi.absoluteFilePath());

            QString title = QString::fromUtf8(f.tag()->title().toCString(true));
            track["title"] = title.isEmpty() ? fi.completeBaseName() : title;

            track["trackNumber"] = static_cast<int>(f.tag()->track());

            if (f.audioProperties())
                track["duration"] = f.audioProperties()->lengthInMilliseconds();

            if (properties.contains("DISCNUMBER") && !properties["DISCNUMBER"].isEmpty()) {
                disc = QString::fromUtf8(
                           properties["DISCNUMBER"].front().toCString(true)
                           ).split('/').first().toInt();   // handles "1/2"
            }
            track["discNumber"] = disc;

            // --------------------------------------
            // AVOID DUPLICATE ALBUMS
            // --------------------------------------

            if (groups.contains(key)) {
                QVariantMap existing = groups.value(key);

                QVariantList tracklist = existing["tracks"].toList();
                tracklist << track;
                existing["tracks"] = tracklist;

                groups[key] = existing;
                continue;
            }




            // --------------------------------------
            // CREATE ALBUM ENTRIES
            // --------------------------------------

            QVariantMap entry;

            entry["album"] = album;

            entry["artist"] = album_artist;

            entry["track_one"] =
                QUrl::fromLocalFile(
                    fi.absoluteFilePath()
                    );

            entry["tracks"] = QVariantList{ QVariant(track) };
            entry["year"] = f.tag()-> year();


            // --------------------------------------
            // EXTRACT EMBEDDED ARTWORK
            // --------------------------------------

            TagLib::List<TagLib::VariantMap> pictures =
                f.file()->complexProperties("PICTURE");

            if (!pictures.isEmpty()) {

                TagLib::ByteVector pictureData =
                    pictures.front()["data"].toByteVector();

                QByteArray imageData(
                    pictureData.data(),
                    pictureData.size()
                    );

                QImage cover;

                if (cover.loadFromData(imageData)) {

                    QString cacheDir =
                        QStandardPaths::writableLocation(
                            QStandardPaths::CacheLocation
                            ) + "/album_art";

                    QDir().mkpath(cacheDir);


                    cover = cover.scaled(450, 450, Qt::KeepAspectRatio, Qt::SmoothTransformation);


                    // ----------------------------------
                    // ARTWORK CACHE PATH
                    // ----------------------------------

                    QString imagePath = cacheDir + "/" + QString::number(qHash(key)) + ".png";

                    if (QFile::exists(imagePath)) {
                        entry["cover"] = QUrl::fromLocalFile(imagePath);
                    } else if (!pictures.isEmpty()) {
                        // ...existing load, scale and save code...
                    }

                    // ----------------------------------
                    // SAVE ARTWORK
                    // ----------------------------------

                    if (cover.save(imagePath, "PNG")) {

                        entry["cover"] =
                            QUrl::fromLocalFile(imagePath);
                    }

                }
            }

            // --------------------------------------
            // INSERT ALBUM
            // --------------------------------------

            groups.insert(key, entry);
        }


        // ------------------------------------------
        // CONVERT MAP TO LIST
        // ------------------------------------------

        QVariantList out;

        for (QVariantMap g : groups) {

            QVariantList tracks = g["tracks"].toList();

            std::sort(tracks.begin(), tracks.end(),
            [](const QVariant &a, const QVariant &b) {
            const QVariantMap ma = a.toMap();
            const QVariantMap mb = b.toMap();

            int da = qMax(1, ma["discNumber"].toInt());
            int db = qMax(1, mb["discNumber"].toInt());
            if (da != db)
                return da < db;

            int na = ma["trackNumber"].toInt();
            int nb = mb["trackNumber"].toInt();

            if (na != nb) {
                if (na == 0) return false;   // untagged tracks go last
                if (nb == 0) return true;
                return na < nb;
            }
                return ma["title"].toString().compare(
                           mb["title"].toString(),
                           Qt::CaseInsensitive) < 0;
            });

            g["tracks"] = tracks;
            out << g;

        }


        // ------------------------------------------
        // SORT ALPHABETICALLY
        // ------------------------------------------

        std::sort(
            out.begin(),
            out.end(),

            [](const QVariant &a, const QVariant &b) {

                return a.toMap()["album"].toString().compare(
                           b.toMap()["album"].toString(),
                           Qt::CaseInsensitive
                           ) < 0;
            }
            );


        return out;
    }

    // ASYNC Stuff
    Q_INVOKABLE void scanAsync(const QUrl &folder) {
        auto *w = new QFutureWatcher<QVariantList>(this);
        connect(w, &QFutureWatcher<QVariantList>::finished, this, [this, w] {
            emit albumsReady(w->result());
            w->deleteLater();
        });
        w->setFuture(QtConcurrent::run([=] { return albums_set(folder); }));
    }
signals:
    void albumsReady(const QVariantList &albums);
    // for scanning the progress of how many albums have been added into the library?
    void scanProgress(int done, int total, const QString &file);

};


// --------------------------------------------------
// MAIN
// --------------------------------------------------

int main(int argc, char *argv[]) {

    QGuiApplication app(argc, argv);


    // ----------------------------------------------
    // APPLICATION INFORMATION
    // ----------------------------------------------

    app.setOrganizationName("synthWV");

    app.setApplicationName("synthWV");


    // --------------------------------------------------
    // SETTINGS
    // --------------------------------------------------
    QSettings settings;


    // ----------------------------------------------
    // SINGLE INSTANCE LOCK
    // ----------------------------------------------

    QLockFile lock(
        QDir::temp().absoluteFilePath(
            "synthwv.lock"
            )
        );

    lock.setStaleLockTime(0);

    if (!lock.tryLock(100)) {

        qWarning(
            "synthWV is already running. "
            "What in the world are you trying to do?"
            );

        return 0;
    }

    // ----------------------------------------------
    // DATABASE (declared before the engine so it outlives it)
    // ----------------------------------------------
    QString dataDir = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    QDir().mkpath(dataDir);
   DatabaseHandler db(dataDir + "/player.db");
    if (!db.isOpen())
    qWarning() << "Play counts disabled: database failed to open";

    // ----------------------------------------------
    // QML ENGINE
    // ----------------------------------------------

    QQmlApplicationEngine engine;


    // ----------------------------------------------
    // IMAGE PROVIDER
    // ----------------------------------------------

    auto *provider = new ArtProvider;

    engine.addImageProvider(
        "art",
        provider
        );


    // ----------------------------------------------
    // ART HELPER REGISTRATION
    // ----------------------------------------------

    ArtHelper helper(provider);

    engine.rootContext()->setContextProperty(
        "artHelper",
        &helper
        );



    // ----------------------------------------------
    // SCANNER REGISTRATION
    // ----------------------------------------------

    Scanner scanner;

    engine.rootContext()->setContextProperty(
        "scanner",
        &scanner
        );

    engine.rootContext()->setContextProperty("db", &db);

    // ----------------------------------------------
    // HANDLE QML CREATION FAILURE
    // ----------------------------------------------

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() {

            QCoreApplication::exit(-1);
        },
        Qt::QueuedConnection
        );


    // ----------------------------------------------
    // LOAD MAIN QML MODULE
    // ----------------------------------------------
    qDebug() << "Starting QML loading...";

    engine.loadFromModule(
        "synthWV",
        "Main"
        );

    qDebug() << "QML loading finished.";

    qDebug() << "Root objects:"
             << engine.rootObjects().size();

    if (engine.rootObjects().isEmpty()) {

        qCritical() << "ERROR: No QML root objects created!";

        return -1;
    }

    qDebug() << "Entering application event loop...";

    return app.exec();
}

#include "main.moc"
