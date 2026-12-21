#pragma once

#include <QObject>
#include <QQuickImageProvider>
#include <QQuickItem>
#include <QString>
#include <QStringList>
#include <QVariantList>

class AndroidBridge : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool isAndroid READ isAndroid CONSTANT)
    Q_PROPERTY(bool isHomeAliasEnabled READ isHomeAliasEnabled NOTIFY homeAliasChanged)
    Q_PROPERTY(bool isDefaultHome READ isDefaultHome NOTIFY homeAliasChanged)
    Q_PROPERTY(QString desktopMode READ desktopMode NOTIFY desktopModeChanged)
    Q_PROPERTY(int batteryPercent READ batteryPercent NOTIFY batteryChanged)
    Q_PROPERTY(bool batteryCharging READ batteryCharging NOTIFY batteryChanged)
    Q_PROPERTY(double brightness READ brightness WRITE setBrightness NOTIFY brightnessChanged)
    Q_PROPERTY(double mediaVolume READ mediaVolume WRITE setMediaVolume NOTIFY audioChanged)
    Q_PROPERTY(bool mediaMuted READ mediaMuted WRITE setMediaMuted NOTIFY audioChanged)
    Q_PROPERTY(QString networkType READ networkType NOTIFY networkChanged)
    Q_PROPERTY(int memUsedMb READ memUsedMb NOTIFY resourcesChanged)
    Q_PROPERTY(int memTotalMb READ memTotalMb NOTIFY resourcesChanged)
    Q_PROPERTY(double storageUsedGb READ storageUsedGb NOTIFY resourcesChanged)
    Q_PROPERTY(double storageTotalGb READ storageTotalGb NOTIFY resourcesChanged)
    Q_PROPERTY(bool notificationAccessGranted READ notificationAccessGranted NOTIFY notificationsChanged)
    Q_PROPERTY(QVariantList notifications READ notifications NOTIFY notificationsChanged)
    Q_PROPERTY(QString deviceModel READ deviceModel CONSTANT)
    Q_PROPERTY(QString osVersion READ osVersion CONSTANT)
    Q_PROPERTY(QVariantList installedApps READ installedApps NOTIFY installedAppsChanged)

public:
    explicit AndroidBridge(QObject* parent = nullptr);

    bool isAndroid() const;
    bool isHomeAliasEnabled() const { return m_homeAliasEnabled; }
    bool isDefaultHome() const { return m_isDefaultHome; }
    QString desktopMode() const { return m_desktopMode; }
    int batteryPercent() const { return m_batteryPercent; }
    bool batteryCharging() const { return m_batteryCharging; }
    double brightness() const { return m_brightness; }
    double mediaVolume() const { return m_mediaVolume; }
    bool mediaMuted() const { return m_mediaMuted; }
    QString networkType() const { return m_networkType; }
    int memUsedMb() const { return m_memUsedMb; }
    int memTotalMb() const { return m_memTotalMb; }
    double storageUsedGb() const { return m_storageUsedGb; }
    double storageTotalGb() const { return m_storageTotalGb; }
    bool notificationAccessGranted() const { return m_notificationAccessGranted; }
    QVariantList notifications() const { return m_notifications; }
    QString deviceModel() const { return m_deviceModel; }
    QString osVersion() const { return m_osVersion; }
    QVariantList installedApps() const { return m_installedApps; }

    Q_INVOKABLE void refreshStatus();
    Q_INVOKABLE void refreshApps();
    Q_INVOKABLE bool launchApp(const QString& packageName);
    Q_INVOKABLE bool setHomeAliasEnabled(bool enabled);
    Q_INVOKABLE bool openDefaultHomeChooser();
    Q_INVOKABLE bool switchToFallbackLauncher();
    Q_INVOKABLE bool openNotificationAccessSettings();
    Q_INVOKABLE void setBrightness(double value);
    Q_INVOKABLE void setMediaVolume(double value);
    Q_INVOKABLE void setMediaMuted(bool muted);
    Q_INVOKABLE void copyToClipboard(const QString& text);
    Q_INVOKABLE void registerCompositor(QQuickItem* compositor);
    Q_INVOKABLE QString execShimmedCommand(const QStringList& command);

signals:
    void homeAliasChanged();
    void desktopModeChanged();
    void batteryChanged();
    void brightnessChanged();
    void audioChanged();
    void networkChanged();
    void resourcesChanged();
    void notificationsChanged();
    void installedAppsChanged();
    void toastRequested(const QString& title, const QString& message);

private:
    bool m_homeAliasEnabled = false;
    bool m_isDefaultHome = false;
    QString m_desktopMode = QStringLiteral("app"); // "app" | "home" | "secondary"
    int m_batteryPercent = 85;
    bool m_batteryCharging = false;
    double m_brightness = 0.7;
    double m_mediaVolume = 0.5;
    bool m_mediaMuted = false;
    QString m_networkType = QStringLiteral("wifi");
    int m_memUsedMb = 4096;
    int m_memTotalMb = 12288;
    double m_storageUsedGb = 64.0;
    double m_storageTotalGb = 256.0;
    bool m_notificationAccessGranted = false;
    QVariantList m_notifications;
    QString m_deviceModel;
    QString m_osVersion;
    QVariantList m_installedApps;
};

class AppIconProvider : public QQuickImageProvider {
public:
    AppIconProvider();
    QImage requestImage(const QString& id, QSize* size, const QSize& requestedSize) override;
};
