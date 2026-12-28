// main.cpp - application entry point.
// The heavy lifting lives elsewhere:
//   artprovider.*       - current-track artwork for QML
//   scanner.*           - TagLib folder scanning, search and albums
//   databasehandler.*   - play counts (SQLite)

#include <QDebug>
#include <QDir>
#include <QGuiApplication>
#include <QLockFile>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QSettings>
#include <QStandardPaths>

#include "artprovider.h"
#include "databasehandler.h"
#include "scanner.h"

namespace {

// --------------------------------------------------
// APPLICATION INFORMATION
// --------------------------------------------------
void setApplicationInfo(QGuiApplication &app)
{
    app.setOrganizationName("synthWV");
    app.setApplicationName("synthWV");
}

// --------------------------------------------------
// SINGLE INSTANCE LOCK
// Returns false if another instance already holds the lock.
// `lock` must outlive the app, so the caller owns it.
// --------------------------------------------------
bool acquireSingleInstanceLock(QLockFile &lock)
{
    lock.setStaleLockTime(0);

    if (!lock.tryLock(100)) {
        qWarning("synthWV is already running. "
                 "What in the world are you trying to do?");
        return false;
    }
    return true;
}

// --------------------------------------------------
// DATA DIRECTORY
// Creates the app data folder (if needed) and returns its path.
// --------------------------------------------------
QString ensureAppDataDir()
{
    QString dataDir = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
                      + "/synthWV";
    QDir().mkpath(dataDir);
    return dataDir;
}

// --------------------------------------------------
// IMAGE PROVIDER
// The engine takes ownership of the provider.
// --------------------------------------------------
ArtProvider *installArtProvider(QQmlApplicationEngine &engine)
{
    auto *provider = new ArtProvider;
    engine.addImageProvider("art", provider);
    return provider;
}

// --------------------------------------------------
// QML CONTEXT OBJECTS
// Names here are what QML refers to: artHelper, scanner, db.
// --------------------------------------------------
void registerContextObjects(QQmlApplicationEngine &engine,
                            ArtHelper &helper,
                            Scanner &scanner,
                            DatabaseHandler &db)
{
    QQmlContext *ctx = engine.rootContext();

    ctx->setContextProperty("artHelper", &helper);
    ctx->setContextProperty("scanner", &scanner);
    ctx->setContextProperty("db", &db);
}

// --------------------------------------------------
// HANDLE QML CREATION FAILURE
// --------------------------------------------------
void exitOnQmlFailure(QQmlApplicationEngine &engine, QGuiApplication &app)
{
    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);
}

// --------------------------------------------------
// LOAD MAIN QML MODULE
// Returns false if no root object was created.
// --------------------------------------------------
bool loadMainQml(QQmlApplicationEngine &engine)
{
    qDebug() << "Starting QML loading...";

    engine.loadFromModule("synthWV", "Main");

    qDebug() << "QML loading finished.";
    qDebug() << "Root objects:" << engine.rootObjects().size();

    if (engine.rootObjects().isEmpty()) {
        qCritical() << "ERROR: No QML root objects created!";
        return false;
    }

    qDebug() << "Entering application event loop...";
    return true;
}

} // namespace


// --------------------------------------------------
// MAIN
// Declaration order matters here: objects are destroyed in reverse,
// and the database must outlive the engine.
// --------------------------------------------------

int main(int argc, char *argv[])
{
    QGuiApplication app(argc, argv);
    setApplicationInfo(app);
    // automatically scales the window on higher rewsolutions (hopefully)?
    QSettings s(QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
                    + "/synthwv.ini", QSettings::IniFormat);
    const double scale = s.value("Player/ui_scale", 0).toDouble();

    // 0 means automatic; a QT_SCALE_FACTOR set by the user takes priority
    if (scale >= 1.0 && scale <= 3.0 && !qEnvironmentVariableIsSet("QT_SCALE_FACTOR"))
        qputenv("QT_SCALE_FACTOR", QByteArray::number(scale));

    QLockFile lock(QDir::temp().absoluteFilePath("synthwv.lock"));
    if (!acquireSingleInstanceLock(lock))
        return 0;

    DatabaseHandler db(ensureAppDataDir() + "/player.db");
    if (!db.isOpen())
        qWarning() << "Play counts disabled: database failed to open";

    QQmlApplicationEngine engine;

    ArtProvider *provider = installArtProvider(engine);
    ArtHelper helper(provider);
    Scanner scanner;

    registerContextObjects(engine, helper, scanner, db);
    exitOnQmlFailure(engine, app);

    if (!loadMainQml(engine))
        return -1;

    return app.exec();
}