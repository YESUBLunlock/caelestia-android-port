#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

#include "androidbridge.hpp"

int main(int argc, char* argv[]) {
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("Caelestia"));
    app.setApplicationName(QStringLiteral("CaelestiaShellAndroid"));

    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QQmlApplicationEngine engine;
    // Prioritize bundled Quickshell-Android Shim modules
    engine.addImportPath(QStringLiteral("qrc:/caelestia/shim"));

    AndroidBridge bridge;
    engine.rootContext()->setContextProperty(QStringLiteral("AndroidBridge"), &bridge);
    engine.addImageProvider(QStringLiteral("appicon"), new AppIconProvider());

    QObject::connect(
        &engine,
        &QQmlApplicationEngine::objectCreationFailed,
        &app,
        []() { QCoreApplication::exit(-1); },
        Qt::QueuedConnection);

    engine.loadFromModule(QStringLiteral("CaelestiaAndroid"), QStringLiteral("Main"));
    return app.exec();
}
