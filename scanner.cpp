#include "scanner.h"

#include <QCoreApplication>
#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QFutureWatcher>
#include <QImage>
#include <QMap>
#include <QStandardPaths>
#include <QStringList>
#include <QVariantMap>
#include <QtConcurrent>
#include <algorithm>

// TAGLIB
#include <taglib/audioproperties.h>
#include <taglib/fileref.h>
#include <taglib/tag.h>
#include <taglib/tfile.h>
#include <taglib/tpropertymap.h>


// ==================================================
// File-local helpers, grouped by what they deal with.
// Nothing in this namespace is visible outside scanner.cpp.
// ==================================================
namespace {

// --------------------------------------------------
// 1. WHICH FILES COUNT AS MUSIC
// --------------------------------------------------

// NOTE: search() accepts .ogx/.oga but the file counter and albums_set()
// do not. This is how the original code behaved, so it is kept as-is
// here, but it is probably unintentional.
QStringList searchNameFilters()
{
    return {
        "*.wav", "*.flac", "*.mp3", "*.m4a",
        "*.ogg", "*.aiff", "*.ogx", "*.oga", "*.aif", "*.opus", "*.wma"
    };
}

QStringList libraryNameFilters()
{
    return {
        "*.wav", "*.flac", "*.mp3", "*.m4a",
        "*.ogg", "*.aiff", "*.aif", "*.opus", "*.wma"
    };
}

QDirIterator makeIterator(const QString &folder, const QStringList &filters)
{
    return QDirIterator(folder, filters, QDir::Files, QDirIterator::Subdirectories);
}

// Counts music files once, up front, so progress can report done/total.
int countAudioFiles(const QString &folder)
{
    int total = 0;
    QDirIterator counter = makeIterator(folder, libraryNameFilters());

    while (counter.hasNext()) {
        counter.next();
        ++total;
    }
    return total;
}


// --------------------------------------------------
// 2. TAGLIB ACCESS
// --------------------------------------------------

TagLib::FileRef openTags(const QFileInfo &fi)
{
    return TagLib::FileRef(QFile::encodeName(fi.absoluteFilePath()).constData(),
                           true, TagLib::AudioProperties::Fast);
}

QString toQString(const TagLib::String &s)
{
    return QString::fromUtf8(s.toCString(true));
}

// Artist/title/album with the fallbacks used by the song list.
struct BasicTags {
    QString artist;
    QString title;
    QString album;
};

BasicTags readBasicTagsWithFallbacks(const TagLib::FileRef &f, const QFileInfo &fi)
{
    BasicTags t;
    t.artist = "Unknown Artist";
    t.title  = fi.completeBaseName();
    t.album  = "[Unknown album]";

    if (!f.isNull() && f.tag()) {
        const QString a  = toQString(f.tag()->artist());
        const QString ti = toQString(f.tag()->title());
        const QString al = toQString(f.tag()->album());

        if (!a.isEmpty())  t.artist = a;
        if (!ti.isEmpty()) t.title  = ti;
        if (!al.isEmpty()) t.album  = al;
    }
    return t;
}

// ALBUMARTIST property, or `fallback` if it is missing/empty.
QString albumArtistOr(TagLib::PropertyMap &props, const QString &fallback)
{
    if (props.contains("ALBUMARTIST") && !props["ALBUMARTIST"].isEmpty())
        return toQString(props["ALBUMARTIST"].front());

    return fallback;
}

// DISCNUMBER property ("1" or "1/2"), 0 if missing.
int discNumber(TagLib::PropertyMap &props)
{
    if (props.contains("DISCNUMBER") && !props["DISCNUMBER"].isEmpty())
        return toQString(props["DISCNUMBER"].front()).split('/').first().toInt();

    return 0;
}


// --------------------------------------------------
// 3. SEARCH: MATCHING + RESULT ROWS
// --------------------------------------------------

bool matchesAllWords(const BasicTags &tags, const QFileInfo &fi, const QStringList &words)
{
    const QString searchable =
        tags.artist + " " +
        tags.title  + " " +
        tags.album  + " " +
        fi.completeBaseName();

    for (const QString &word : words) {
        if (!searchable.contains(word, Qt::CaseInsensitive))
            return false;
    }
    return true;
}

QVariantMap makeSearchResult(const QFileInfo &fi, const TagLib::FileRef &f, const BasicTags &tags)
{
    QVariantMap m;

    m["fileUrl"]      = QUrl::fromLocalFile(fi.absoluteFilePath());
    m["fileBaseName"] = fi.completeBaseName();
    m["folderName"]   = fi.dir().dirName();

    m["artist"] = tags.artist;
    m["title"]  = tags.title;
    m["album"]  = tags.album;

    if (f.audioProperties())
        m["duration"] = f.audioProperties()->lengthInMilliseconds();

    // needed for sorting by album (disc, then track number)
    if (!f.isNull() && f.tag())
        m["trackNumber"] = static_cast<int>(f.tag()->track());

    if (!f.isNull() && f.file()) {
        TagLib::PropertyMap props = f.file()->properties();
        m["discNumber"] = discNumber(props);
    }

    return m;
}


// --------------------------------------------------
// 4. ALBUMS: COVER ART
// --------------------------------------------------

// Extracts the first embedded picture, scales it to 450x450 and writes
// it to the cache folder. Returns an empty QUrl if there is no usable art.
QUrl extractCoverToCache(const TagLib::FileRef &f, const QString &albumKey)
{
    const TagLib::List<TagLib::VariantMap> pictures =
        f.file()->complexProperties("PICTURE");

    if (pictures.isEmpty())
        return QUrl();

    const TagLib::ByteVector pictureData = pictures.front()["data"].toByteVector();
    const QByteArray imageData(pictureData.data(), pictureData.size());

    QImage cover;
    if (!cover.loadFromData(imageData))
        return QUrl();

    const QString cacheDir =
        QStandardPaths::writableLocation(QStandardPaths::CacheLocation) + "/album_art";
    QDir().mkpath(cacheDir);

    cover = cover.scaled(450, 450, Qt::KeepAspectRatio, Qt::SmoothTransformation);

    const QString imagePath =
        cacheDir + "/" + QString::number(qHash(albumKey)) + ".png";

    // TODO (kept from original): this check happens AFTER the image has been
    // decoded and scaled, and the file is re-saved below regardless, so the
    // cache doesn't actually save any work yet.
    QUrl result;
    if (QFile::exists(imagePath))
        result = QUrl::fromLocalFile(imagePath);

    if (cover.save(imagePath, "PNG"))
        result = QUrl::fromLocalFile(imagePath);

    return result;
}


// --------------------------------------------------
// 5. ALBUMS: BUILDING ENTRIES
// --------------------------------------------------

QVariantMap makeTrackEntry(const QFileInfo &fi, const TagLib::FileRef &f, int disc)
{
    QVariantMap track;

    track["fileUrl"] = QUrl::fromLocalFile(fi.absoluteFilePath());

    const QString title = toQString(f.tag()->title());
    track["title"] = title.isEmpty() ? fi.completeBaseName() : title;

    track["trackNumber"] = static_cast<int>(f.tag()->track());

    if (f.audioProperties())
        track["duration"] = f.audioProperties()->lengthInMilliseconds();

    track["discNumber"] = disc;

    return track;
}

QVariantMap makeAlbumEntry(const QFileInfo &fi,
                           const TagLib::FileRef &f,
                           const QString &albumKey,
                           const QString &album,
                           const QString &albumArtist,
                           const QVariantMap &firstTrack)
{
    QVariantMap entry;

    entry["album"]     = album;
    entry["artist"]    = albumArtist;
    entry["track_one"] = QUrl::fromLocalFile(fi.absoluteFilePath());
    entry["tracks"]    = QVariantList{ QVariant(firstTrack) };
    entry["year"]      = f.tag()->year();

    const QUrl cover = extractCoverToCache(f, albumKey);
    if (!cover.isEmpty())
        entry["cover"] = cover;

    return entry;
}

// Same copy-then-store approach as the original code.
void appendTrackToGroup(QMap<QString, QVariantMap> &groups,
                        const QString &key,
                        const QVariantMap &track)
{
    QVariantMap existing = groups.value(key);

    QVariantList tracklist = existing["tracks"].toList();
    tracklist << track;
    existing["tracks"] = tracklist;

    groups[key] = existing;
}


// --------------------------------------------------
// 6. SORTING + FINAL OUTPUT
// --------------------------------------------------

// Album page: disc, then track number (untagged last), then title.
void sortTracks(QVariantList &tracks)
{
    std::sort(tracks.begin(), tracks.end(),
              [](const QVariant &a, const QVariant &b) {
                  const QVariantMap ma = a.toMap();
                  const QVariantMap mb = b.toMap();

                  const int da = qMax(1, ma["discNumber"].toInt());
                  const int db = qMax(1, mb["discNumber"].toInt());
                  if (da != db)
                      return da < db;

                  const int na = ma["trackNumber"].toInt();
                  const int nb = mb["trackNumber"].toInt();

                  if (na != nb) {
                      /* if (na == 0) return false;   // untagged tracks go last
                      if (nb == 0) return true;
                    TO BE RESERVED FOR A LATER SETTING */
                      return na < nb;
                  }
                  return ma["title"].toString().compare(
                             mb["title"].toString(), Qt::CaseInsensitive) < 0;
              });
}

void sortAlbumsAlphabetically(QVariantList &albums)
{
    std::sort(albums.begin(), albums.end(),
              [](const QVariant &a, const QVariant &b) {
                  return a.toMap()["album"].toString().compare(
                             b.toMap()["album"].toString(), Qt::CaseInsensitive) < 0;
              });
}

// Song list: "title", "album" or "duration"; add "_revrs" to flip any of them.
void setSortMode(QVariantList &songs, const QString &mode)
{
    auto cmp = [](const QVariantMap &a, const QVariantMap &b, const char *key) {
        return a[key].toString().compare(b[key].toString(), Qt::CaseInsensitive);
    };

    // untagged tracks (0) go last
    auto trackCmp = [](const QVariantMap &a, const QVariantMap &b) {
        const int na = a["trackNumber"].toInt();
        const int nb = b["trackNumber"].toInt();
        if (na == nb) return 0;
       /* if (na == 0)  return 1;
        if (nb == 0)  return -1;
        TO BE ACTIVATED BY TOGGLING, NA ATM*/
        return na < nb ? -1 : 1;
    };

    auto discCmp = [](const QVariantMap &a, const QVariantMap &b) {
        return qMax(1, a["discNumber"].toInt()) - qMax(1, b["discNumber"].toInt());
    };

    const QString suffix = QStringLiteral("_revrs");
    const bool reverse = mode.endsWith(suffix);
    const QString base = reverse ? mode.chopped(suffix.size()) : mode;

    std::sort(songs.begin(), songs.end(),
              [&](const QVariant &a, const QVariant &b) {
                  const QVariantMap ma = a.toMap();
                  const QVariantMap mb = b.toMap();
                  int r = 0;

                  if (base == "album") {
                      r = cmp(ma, mb, "album");
                      if (r == 0) r = discCmp(ma, mb);
                      if (r == 0) r = trackCmp(ma, mb);
                      if (r == 0) r = cmp(ma, mb, "title");
                  } else if (base == "artist") {
                      r = cmp(ma, mb, "artist");
                      if (r == 0) r = cmp(ma, mb, "album");
                      if (r == 0) r = discCmp(ma, mb);
                      if (r == 0) r = trackCmp(ma, mb);
                      if (r == 0) r = cmp(ma, mb, "title");
                  } else if (base == "duration") {
                      r = ma["duration"].toInt() - mb["duration"].toInt();
                      if (r == 0) r = cmp(ma, mb, "title");
                  } else {                           // "title" (default)
                      r = cmp(ma, mb, "title");
                      if (r == 0) r = cmp(ma, mb, "artist");
                  }

                  return reverse ? r > 0 : r < 0;
              });
}

// Turns the key->album map into the sorted list QML expects.
QVariantList finaliseAlbums(const QMap<QString, QVariantMap> &groups)
{
    QVariantList out;

    for (QVariantMap g : groups) {
        QVariantList tracks = g["tracks"].toList();
        sortTracks(tracks);
        if (!g["hasAlbumArtist"].toBool()) {
            QMap<QString, int> counts;
            QString top;
            for (const QVariant &t : tracks) {
                const QString a = t.toMap()["artist"].toString();
                if (++counts[a] > counts.value(top))
                    top = a;
            }

            if (counts.value(top) * 2 <= tracks.size())
                g["artist"] = "Various Artists";
            else if (!top.isEmpty())
                g["artist"] = top;
        }
        g["tracks"] = tracks;
        out << g;
    }

    sortAlbumsAlphabetically(out);
    return out;
}

} // namespace


// ==================================================
// PUBLIC API
// ==================================================

Scanner::Scanner(QObject *parent)
    : QObject(parent)
{
}

// --------------------------------------------------
// SEARCH MUSIC FILES
// --------------------------------------------------
QVariantList Scanner::search(const QUrl &folder, const QString &text)
{
    const QString root = folder.toLocalFile();
    const QStringList words = text.split(' ', Qt::SkipEmptyParts);

    const int total = countAudioFiles(root);
    int done = 0;

    QVariantList out;
    QDirIterator it = makeIterator(root, searchNameFilters());

    while (it.hasNext()) {
        const QFileInfo fi(it.next());
        ++done;

        if (done % 5 == 0 || done == total)
            emit scanProgress(done, total, fi.completeBaseName());

        const TagLib::FileRef f = openTags(fi);
        const BasicTags tags = readBasicTagsWithFallbacks(f, fi);

        if (!matchesAllWords(tags, fi, words))
            continue;

        out << makeSearchResult(fi, f, tags);
    }

    setSortMode(out, m_songSort);
    return out;
}

// --------------------------------------------------
// ALBUM COLLECTION
// --------------------------------------------------
QVariantList Scanner::albums_set(const QUrl &folder)
{
    QMap<QString, QVariantMap> groups;
    QDirIterator it = makeIterator(folder.toLocalFile(), libraryNameFilters());

    while (it.hasNext()) {
        const QFileInfo fi(it.next());
        const TagLib::FileRef f = openTags(fi);

        if (f.isNull() || !f.tag())
            continue;

        // metadata
        const QString artist = toQString(f.tag()->artist());
        QString album        = toQString(f.tag()->album());

        TagLib::PropertyMap props = f.file()->properties();
        const QString tagged = albumArtistOr(props, QString());
        const QString albumArtist = !tagged.isEmpty() ? tagged
                                    : !artist.isEmpty() ? artist
                                                        : "Unknown Artist";

        if (album.isEmpty()) album = "[Unknown album]";

        // no ALBUMARTIST: songs in the same folder belong together
        const QString key = (tagged.isEmpty() ? fi.absolutePath() : tagged)
                            + " - " + album;
        const QVariantMap track = makeTrackEntry(fi, f, discNumber(props));

        if (groups.contains(key)) {
            appendTrackToGroup(groups, key, track);
            continue;
        }

        QVariantMap entry = makeAlbumEntry(fi, f, key, album, albumArtist, track);
        entry["hasAlbumArtist"] = !tagged.isEmpty();
        groups.insert(key, entry);

        groups.insert(key, makeAlbumEntry(fi, f, key, album, albumArtist, track));
    }

    return finaliseAlbums(groups);
}

// --------------------------------------------------
// ASYNC
// --------------------------------------------------
void Scanner::scanAsync(const QUrl &folder)
{
    auto *w = new QFutureWatcher<QVariantList>(this);

    connect(w, &QFutureWatcher<QVariantList>::finished, this, [this, w] {
        emit albumsReady(w->result());
        w->deleteLater();
    });

    w->setFuture(QtConcurrent::run([=] { return albums_set(folder); }));
}