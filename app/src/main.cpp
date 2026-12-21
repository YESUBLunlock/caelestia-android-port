#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlError>
#include <QQuickStyle>
#include <QDebug>

#include "androidbridge.hpp"

#ifdef CAELESTIA_WITH_M3SHAPES
extern void qml_register_types_M3Shapes();
#endif

#ifdef CAELESTIA_WITH_UPSTREAM_PLUGINS
extern void qml_register_types_Caelestia_Blobs();
#endif

int main(int argc, char* argv[]) {
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("Caelestia"));
    app.setApplicationName(QStringLiteral("CaelestiaShellAndroid"));

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QQmlApplicationEngine engine;
    // Prioritize bundled Quickshell-Android Shim modules
    engine.addImportPath(QStringLiteral("qrc:/caelestia/shim"));

    bool hasM3Shapes = false;
#ifdef CAELESTIA_WITH_M3SHAPES
    qml_register_types_M3Shapes();
    hasM3Shapes = true;
#endif

    bool hasUpstreamPlugins = false;
#ifdef CAELESTIA_WITH_UPSTREAM_PLUGINS
    qml_register_types_Caelestia_Blobs();
    hasUpstreamPlugins = true;
#endif

    AndroidBridge bridge;
    engine.rootContext()->setContextProperty(QStringLiteral("AndroidBridge"), &bridge);
    engine.rootContext()->setContextProperty(QStringLiteral("HasM3Shapes"), hasM3Shapes);
    engine.rootContext()->setContextProperty(QStringLiteral("HasUpstreamPlugins"), hasUpstreamPlugins);
    engine.addImageProvider(QStringLiteral("appicon"), new AppIconProvider());

    QObject::connect(&engine, &QQmlApplicationEngine::warnings, &app, [](const QList<QQmlError>& warnings) {
        for (const auto& w : warnings)
            qWarning().noquote() << "[QML]" << w.toString();
    });

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);

    engine.loadFromModule(QStringLiteral("CaelestiaAndroid"), QStringLiteral("Main"));
    return app.exec();
}
