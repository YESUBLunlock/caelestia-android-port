#pragma once

#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

class WlrLayershellAttached : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString layerNamespace READ layerNamespace WRITE setLayerNamespace NOTIFY layerNamespaceChanged)
    Q_PROPERTY(int layer READ layer WRITE setLayer NOTIFY layerChanged)
    Q_PROPERTY(int exclusionMode READ exclusionMode WRITE setExclusionMode NOTIFY exclusionModeChanged)
    Q_PROPERTY(int keyboardFocus READ keyboardFocus WRITE setKeyboardFocus NOTIFY keyboardFocusChanged)
    // Note: QML exposes property "namespace" via attached object registration
    Q_PROPERTY(QString namespace READ layerNamespace WRITE setLayerNamespace NOTIFY layerNamespaceChanged)

public:
    explicit WlrLayershellAttached(QObject* parent = nullptr);

    QString layerNamespace() const { return m_namespace; }
    void setLayerNamespace(const QString& ns);

    int layer() const { return m_layer; }
    void setLayer(int layer);

    int exclusionMode() const { return m_exclusionMode; }
    void setExclusionMode(int mode);

    int keyboardFocus() const { return m_keyboardFocus; }
    void setKeyboardFocus(int focus);

signals:
    void layerNamespaceChanged();
    void layerChanged();
    void exclusionModeChanged();
    void keyboardFocusChanged();

private:
    QString m_namespace;
    int m_layer = 2; // Top
    int m_exclusionMode = 0; // Normal
    int m_keyboardFocus = 0; // None
};

class WlrLayershell : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_UNCREATABLE("WlrLayershell is an attached property type")
    QML_ATTACHED(WlrLayershellAttached)

public:
    explicit WlrLayershell(QObject* parent = nullptr) : QObject(parent) {}

    static WlrLayershellAttached* qmlAttachedProperties(QObject* object);
};

namespace WlrLayer {
Q_NAMESPACE
QML_ELEMENT
enum Layer {
    Background = 0,
    Bottom = 1,
    Top = 2,
    Overlay = 3,
};
Q_ENUM_NS(Layer)
} // namespace WlrLayer

namespace WlrKeyboardFocus {
Q_NAMESPACE
QML_ELEMENT
enum Focus {
    None = 0,
    Exclusive = 1,
    OnDemand = 2,
};
Q_ENUM_NS(Focus)
} // namespace WlrKeyboardFocus

namespace ExclusionMode {
Q_NAMESPACE
QML_ELEMENT
enum Mode {
    Normal = 0,
    Ignore = 1,
    Auto = 2,
};
Q_ENUM_NS(Mode)
} // namespace ExclusionMode
