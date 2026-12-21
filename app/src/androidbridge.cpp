#include "androidbridge.hpp"
#include "panelwindow.hpp"

#include <QClipboard>
#include <QColor>
#include <QGuiApplication>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QPainter>
#include <QSysInfo>

#ifdef Q_OS_ANDROID
#include <QJniObject>
#include <QCoreApplication>
#endif

AndroidBridge::AndroidBridge(QObject* parent)
    : QObject(parent)
    , m_deviceModel(QSysInfo::prettyProductName())
    , m_osVersion(QSysInfo::productVersion()) {
#ifdef Q_OS_ANDROID
    const QJniObject model = QJniObject::getStaticObjectField("android/os/Build", "MODEL", "Ljava/lang/String;");
    const QJniObject rel = QJniObject::getStaticObjectField("android/os/Build$VERSION", "RELEASE", "Ljava/lang/String;");
    if (model.isValid())
        m_deviceModel = model.toString();
    if (rel.isValid())
        m_osVersion = QStringLiteral("Android %1").arg(rel.toString());
#endif
    refreshStatus();
    refreshApps();
}

bool AndroidBridge::isAndroid() const {
#ifdef Q_OS_ANDROID
    return true;
#else
    return false;
#endif
}

void AndroidBridge::refreshStatus() {
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (!ctx.isValid())
        return;

    m_homeAliasEnabled = QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "isHomeAliasEnabled",
        "(Landroid/content/Context;)Z",
        ctx.object());

    m_isDefaultHome = QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "isDefaultHome",
        "(Landroid/content/Context;)Z",
        ctx.object());

    const QJniObject mode = QJniObject::callStaticObjectMethod(
        "dev/caelestia/android/CaelestiaBridge",
        "getDesktopMode",
        "(Landroid/content/Context;)Ljava/lang/String;",
        ctx.object());
    if (mode.isValid())
        m_desktopMode = mode.toString();

    m_batteryPercent = QJniObject::callStaticMethod<jint>(
        "dev/caelestia/android/CaelestiaBridge",
        "getBatteryPercent",
        "(Landroid/content/Context;)I",
        ctx.object());

    m_batteryCharging = QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "isBatteryCharging",
        "(Landroid/content/Context;)Z",
        ctx.object());

    m_mediaVolume = QJniObject::callStaticMethod<jint>(
        "dev/caelestia/android/CaelestiaBridge",
        "getMediaVolumePercent",
        "(Landroid/content/Context;)I",
        ctx.object()) / 100.0;

    m_mediaMuted = QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "isMediaMuted",
        "(Landroid/content/Context;)Z",
        ctx.object());

    const QJniObject net = QJniObject::callStaticObjectMethod(
        "dev/caelestia/android/CaelestiaBridge",
        "getNetworkType",
        "(Landroid/content/Context;)Ljava/lang/String;",
        ctx.object());
    if (net.isValid())
        m_networkType = net.toString();

    m_memUsedMb = QJniObject::callStaticMethod<jint>(
        "dev/caelestia/android/CaelestiaBridge",
        "getMemoryUsedMb",
        "(Landroid/content/Context;)I",
        ctx.object());

    m_memTotalMb = QJniObject::callStaticMethod<jint>(
        "dev/caelestia/android/CaelestiaBridge",
        "getMemoryTotalMb",
        "(Landroid/content/Context;)I",
        ctx.object());

    m_storageUsedGb = QJniObject::callStaticMethod<jdouble>(
        "dev/caelestia/android/CaelestiaBridge",
        "getStorageUsedGb",
        "(Landroid/content/Context;)D",
        ctx.object());

    m_storageTotalGb = QJniObject::callStaticMethod<jdouble>(
        "dev/caelestia/android/CaelestiaBridge",
        "getStorageTotalGb",
        "(Landroid/content/Context;)D",
        ctx.object());

    m_notificationAccessGranted = QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "isNotificationAccessGranted",
        "(Landroid/content/Context;)Z",
        ctx.object());

    QVariantList nextNotifs;
    const QJniObject notifJson = QJniObject::callStaticObjectMethod(
        "dev/caelestia/android/CaelestiaBridge",
        "getNotificationsJson",
        "()Ljava/lang/String;");
    if (notifJson.isValid()) {
        const QJsonDocument doc = QJsonDocument::fromJson(notifJson.toString().toUtf8());
        for (const QJsonValue& v : doc.array())
            nextNotifs.append(v.toObject().toVariantMap());
    }
    m_notifications = nextNotifs;

    emit homeAliasChanged();
    emit desktopModeChanged();
    emit batteryChanged();
    emit audioChanged();
    emit networkChanged();
    emit resourcesChanged();
    emit notificationsChanged();
#endif
}

void AndroidBridge::refreshApps() {
    QVariantList apps;
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (ctx.isValid()) {
        const QJniObject jsonStr = QJniObject::callStaticObjectMethod(
            "dev/caelestia/android/CaelestiaBridge",
            "listInstalledAppsJson",
            "(Landroid/content/Context;)Ljava/lang/String;",
            ctx.object());
        if (jsonStr.isValid()) {
            const QJsonDocument doc = QJsonDocument::fromJson(jsonStr.toString().toUtf8());
            for (const QJsonValue& v : doc.array()) {
                apps.append(v.toObject().toVariantMap());
            }
        }
    }
#else
    apps.append(QVariantMap{{"label", "Terminal"}, {"packageName", "dev.caelestia.mock.terminal"}});
    apps.append(QVariantMap{{"label", "Files"}, {"packageName", "dev.caelestia.mock.files"}});
    apps.append(QVariantMap{{"label", "Browser"}, {"packageName", "dev.caelestia.mock.browser"}});
    apps.append(QVariantMap{{"label", "Settings"}, {"packageName", "dev.caelestia.mock.settings"}});
#endif
    m_installedApps = apps;
    emit installedAppsChanged();
}

bool AndroidBridge::launchApp(const QString& packageName) {
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (!ctx.isValid())
        return false;
    return QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "launchApp",
        "(Landroid/content/Context;Ljava/lang/String;)Z",
        ctx.object(),
        QJniObject::fromString(packageName).object<jstring>());
#else
    emit toastRequested(QStringLiteral("Launch App"), packageName);
    return true;
#endif
}

bool AndroidBridge::setHomeAliasEnabled(bool enabled) {
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (!ctx.isValid())
        return false;
    const bool ok = QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "setHomeAliasEnabled",
        "(Landroid/content/Context;Z)Z",
        ctx.object(),
        static_cast<jboolean>(enabled));
    refreshStatus();
    return ok;
#else
    m_homeAliasEnabled = enabled;
    emit homeAliasChanged();
    return true;
#endif
}

bool AndroidBridge::openDefaultHomeChooser() {
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (!ctx.isValid())
        return false;
    return QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "openDefaultHomeSettings",
        "(Landroid/content/Context;)Z",
        ctx.object());
#else
    emit toastRequested(QStringLiteral("Home Settings"), QStringLiteral("Unavailable on desktop"));
    return false;
#endif
}

bool AndroidBridge::switchToFallbackLauncher() {
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (!ctx.isValid())
        return false;
    return QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "switchToFallbackLauncher",
        "(Landroid/content/Context;)Z",
        ctx.object());
#else
    emit toastRequested(QStringLiteral("Dual Desktop"), QStringLiteral("Switch to OEM launcher"));
    return true;
#endif
}

bool AndroidBridge::openNotificationAccessSettings() {
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (!ctx.isValid())
        return false;
    return QJniObject::callStaticMethod<jboolean>(
        "dev/caelestia/android/CaelestiaBridge",
        "openNotificationAccessSettings",
        "(Landroid/content/Context;)Z",
        ctx.object());
#else
    emit toastRequested(QStringLiteral("Notifications"), QStringLiteral("Access settings unavailable on desktop"));
    return false;
#endif
}

void AndroidBridge::setBrightness(double value) {
    const double clamped = qBound(0.05, value, 1.0);
    if (qFuzzyCompare(m_brightness, clamped))
        return;
    m_brightness = clamped;
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (ctx.isValid()) {
        QJniObject::callStaticMethod<void>(
            "dev/caelestia/android/CaelestiaBridge",
            "setWindowBrightness",
            "(Landroid/content/Context;F)V",
            ctx.object(),
            static_cast<jfloat>(clamped));
    }
#endif
    emit brightnessChanged();
}

void AndroidBridge::setMediaVolume(double value) {
    const double clamped = qBound(0.0, value, 1.0);
    if (qFuzzyCompare(m_mediaVolume, clamped))
        return;
    m_mediaVolume = clamped;
    if (m_mediaVolume > 0.0 && m_mediaMuted)
        m_mediaMuted = false;
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (ctx.isValid()) {
        QJniObject::callStaticMethod<void>(
            "dev/caelestia/android/CaelestiaBridge",
            "setMediaVolumePercent",
            "(Landroid/content/Context;I)V",
            ctx.object(),
            static_cast<jint>(qRound(clamped * 100.0)));
    }
#endif
    emit audioChanged();
}

void AndroidBridge::setMediaMuted(bool muted) {
    if (m_mediaMuted == muted)
        return;
    m_mediaMuted = muted;
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (ctx.isValid()) {
        QJniObject::callStaticMethod<void>(
            "dev/caelestia/android/CaelestiaBridge",
            "setMediaMuted",
            "(Landroid/content/Context;Z)V",
            ctx.object(),
            static_cast<jboolean>(muted));
    }
#endif
    emit audioChanged();
}

void AndroidBridge::copyToClipboard(const QString& text) {
    if (auto* cb = QGuiApplication::clipboard())
        cb->setText(text);
}

void AndroidBridge::registerCompositor(QQuickItem* compositor) {
    PanelWindow::setCompositor(compositor);
}

QString AndroidBridge::execShimmedCommand(const QStringList& command) {
    if (command.isEmpty())
        return {};

    const QString bin = command.first().section('/', -1);

    if (bin == QLatin1String("brightnessctl")) {
        if (command.size() >= 3 && command[1] == QLatin1String("s")) {
            QString pct = command[2];
            pct.remove('%');
            bool ok = false;
            const double val = pct.toDouble(&ok);
            if (ok)
                setBrightness(val / 100.0);
        }
        return QStringLiteral("%1%").arg(qRound(m_brightness * 100.0));
    }
    if (bin == QLatin1String("nmcli")) {
        if (m_networkType == QLatin1String("wifi"))
            return QStringLiteral("*:100:Android-WiFi:WPA2\n");
        if (m_networkType == QLatin1String("cellular"))
            return QStringLiteral("*:80:Cellular:LTE\n");
        if (m_networkType == QLatin1String("ethernet"))
            return QStringLiteral("*:100:Ethernet:wired\n");
        return {};
    }
    if (bin == QLatin1String("wl-copy")) {
        if (command.size() >= 2)
            copyToClipboard(command.mid(1).join(' '));
        return {};
    }
    if (bin == QLatin1String("notify-send")) {
        emit toastRequested(QStringLiteral("Notification"), command.mid(1).join(' '));
        return {};
    }
    if (bin == QLatin1String("quickshell") && command.contains(QLatin1String("--version"))) {
        return QStringLiteral("quickshell-android-shim 0.1.0");
    }
    if (bin == QLatin1String("caelestia") && command.contains(QLatin1String("--version"))) {
        return QStringLiteral("caelestia-android-port 0.1.0");
    }
    if (bin == QLatin1String("sh") && command.size() >= 3 && command[2].contains(QLatin1String("caelestia --version"))) {
        return QStringLiteral("caelestia-android-port 0.1.0");
    }
    if (bin == QLatin1String("hyprctl")) {
        return QStringLiteral("{}");
    }
    if (bin == QLatin1String("ddcutil") || bin == QLatin1String("asdbctl")) {
        return {};
    }
    return {};
}

AppIconProvider::AppIconProvider()
    : QQuickImageProvider(QQuickImageProvider::Image) {}

QImage AppIconProvider::requestImage(const QString& id, QSize* size, const QSize& requestedSize) {
    const int dim = requestedSize.isValid() && requestedSize.width() > 0 ? requestedSize.width() : 96;
#ifdef Q_OS_ANDROID
    const QJniObject ctx = QNativeInterface::QAndroidApplication::context();
    if (ctx.isValid()) {
        const QJniObject arr = QJniObject::callStaticObjectMethod(
            "dev/caelestia/android/CaelestiaBridge",
            "getAppIconPng",
            "(Landroid/content/Context;Ljava/lang/String;I)[B",
            ctx.object(),
            QJniObject::fromString(id).object<jstring>(),
            static_cast<jint>(dim));
        if (arr.isValid()) {
            QJniEnvironment env;
            const auto byteArray = arr.object<jbyteArray>();
            const jsize len = env->GetArrayLength(byteArray);
            if (len > 0) {
                QByteArray png(len, Qt::Uninitialized);
                env->GetByteArrayRegion(byteArray, 0, len, reinterpret_cast<jbyte*>(png.data()));
                QImage img;
                if (img.loadFromData(png, "PNG")) {
                    if (size)
                        *size = img.size();
                    return img;
                }
            }
        }
    }
#endif
    QImage fallback(dim, dim, QImage::Format_ARGB32_Premultiplied);
    fallback.fill(Qt::transparent);
    QPainter p(&fallback);
    p.setRenderHint(QPainter::Antialiasing, true);
    p.setBrush(QColor("#3E4A59"));
    p.setPen(Qt::NoPen);
    p.drawRoundedRect(0, 0, dim, dim, dim * 0.28, dim * 0.28);
    p.setPen(QColor("#E3E8EF"));
    const QString glyph = id.isEmpty() ? QStringLiteral("?") : id.section('.', -1).left(1).toUpper();
    p.drawText(fallback.rect(), Qt::AlignCenter, glyph);
    if (size)
        *size = fallback.size();
    return fallback;
}
