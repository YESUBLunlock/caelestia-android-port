#include "wlrlayershell.hpp"

WlrLayershellAttached::WlrLayershellAttached(QObject* parent)
    : QObject(parent) {}

void WlrLayershellAttached::setLayerNamespace(const QString& ns) {
    if (m_namespace == ns)
        return;
    m_namespace = ns;
    emit layerNamespaceChanged();
}

void WlrLayershellAttached::setLayer(int layer) {
    if (m_layer == layer)
        return;
    m_layer = layer;
    emit layerChanged();
}

void WlrLayershellAttached::setExclusionMode(int mode) {
    if (m_exclusionMode == mode)
        return;
    m_exclusionMode = mode;
    emit exclusionModeChanged();
}

void WlrLayershellAttached::setKeyboardFocus(int focus) {
    if (m_keyboardFocus == focus)
        return;
    m_keyboardFocus = focus;
    emit keyboardFocusChanged();
}

WlrLayershellAttached* WlrLayershell::qmlAttachedProperties(QObject* object) {
    return new WlrLayershellAttached(object);
}
