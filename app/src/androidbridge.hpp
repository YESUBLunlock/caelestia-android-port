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
    QString deviceModel() const { return m_deviceModel; }
    QString osVersion() const { return m_osVersion; }
    QVariantList installedApps() const { return m_installedApps; }

    Q_INVOKABLE void refreshStatus();
    Q_INVOKABLE void refreshApps();
    Q_INVOKABLE bool launchApp(const QString& packageName);
    Q_INVOKABLE bool setHomeAliasEnabled(bool enabled);
    Q_INVOKABLE bool openDefaultHomeChooser();
    Q_INVOKABLE bool switchToFallbackLauncher();
    Q_INVOKABLE void setBrightness(double value);
    Q_INVOKABLE void copyToClipboard(const QString& text);
    Q_INVOKABLE void registerCompositor(QQuickItem* compositor);
    Q_INVOKABLE QString execShimmedCommand(const QStringList& command);

signals:
    void homeAliasChanged();
    void desktopModeChanged();
    void batteryChanged();
    void brightnessChanged();
    void installedAppsChanged();
    void toastRequested(const QString& title, const QString& message);

private:
    bool m_homeAliasEnabled = false;
    bool m_isDefaultHome = false;
    QString m_desktopMode = QStringLiteral("app"); // "app" | "home" | "secondary"
    int m_batteryPercent = 85;
    bool m_batteryCharging = false;
    double m_brightness = 0.7;
    QString m_deviceModel;
    QString m_osVersion;
    QVariantList m_installedApps;
};

class AppIconProvider : public QQuickImageProvider {
public:
    AppIconProvider();
    QImage requestImage(const QString& id, QSize* size, const QSize& requestedSize) override;
};
