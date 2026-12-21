#include "panelwindow.hpp"

#include <QQmlEngine>

#include "wlrlayershell.hpp"

QQuickItem* PanelWindow::s_compositor = nullptr;
QList<PanelWindow*> PanelWindow::s_instances;

void PanelWindow::setCompositor(QQuickItem* compositor) {
    s_compositor = compositor;
    if (!s_compositor)
        return;
    for (PanelWindow* panel : std::as_const(s_instances)) {
        if (panel && panel->m_completed)
            panel->attachToCompositor();
    }
}

PanelWindow::PanelWindow(QObject* parent)
    : QObject(parent)
    , m_contentItem(new QQuickItem())
    , m_anchors(new PanelAnchors(this))
    , m_surfaceFormat(new PanelSurfaceFormat(this)) {
    s_instances.append(this);
    QQmlEngine::setObjectOwnership(m_contentItem, QQmlEngine::CppOwnership);
    connect(m_contentItem, &QQuickItem::widthChanged, this, &PanelWindow::widthChanged);
    connect(m_contentItem, &QQuickItem::heightChanged, this, &PanelWindow::heightChanged);
    connect(m_contentItem, &QQuickItem::implicitWidthChanged, this, &PanelWindow::implicitWidthChanged);
    connect(m_contentItem, &QQuickItem::implicitHeightChanged, this, &PanelWindow::implicitHeightChanged);
    connect(m_contentItem, &QQuickItem::visibleChanged, this, &PanelWindow::visibleChanged);
    connect(m_anchors, &PanelAnchors::changed, this, &PanelWindow::syncGeometry);
}

PanelWindow::~PanelWindow() {
    s_instances.removeAll(this);
    delete m_contentItem;
}

void PanelWindow::setScreen(QObject* screen) {
    if (m_screen == screen)
        return;
    m_screen = screen;
    emit screenChanged();
}

void PanelWindow::setColor(const QColor& color) {
    if (m_color == color)
        return;
    m_color = color;
    emit colorChanged();
}

void PanelWindow::setMask(QObject* mask) {
    if (m_mask == mask)
        return;
    m_mask = mask;
    emit maskChanged();
}

bool PanelWindow::visible() const {
    return m_contentItem->isVisible();
}

void PanelWindow::setVisible(bool visible) {
    m_contentItem->setVisible(visible);
}

void PanelWindow::setFocusable(bool focusable) {
    if (m_focusable == focusable)
        return;
    m_focusable = focusable;
    emit focusableChanged();
}

qreal PanelWindow::width() const {
    return m_contentItem->width();
}

void PanelWindow::setWidth(qreal width) {
    m_contentItem->setWidth(width);
}

qreal PanelWindow::height() const {
    return m_contentItem->height();
}

void PanelWindow::setHeight(qreal height) {
    m_contentItem->setHeight(height);
}

qreal PanelWindow::implicitWidth() const {
    return m_contentItem->implicitWidth();
}

void PanelWindow::setImplicitWidth(qreal width) {
    m_contentItem->setImplicitWidth(width);
}

qreal PanelWindow::implicitHeight() const {
    return m_contentItem->implicitHeight();
}

void PanelWindow::setImplicitHeight(qreal height) {
    m_contentItem->setImplicitHeight(height);
}

QQmlListProperty<QObject> PanelWindow::data() {
    return QQmlListProperty<QObject>(
        this,
        nullptr,
        &PanelWindow::appendData,
        &PanelWindow::countData,
        &PanelWindow::atData,
        &PanelWindow::clearData);
}

void PanelWindow::componentComplete() {
    m_completed = true;
    attachToCompositor();
    syncGeometry();
}

void PanelWindow::attachToCompositor() {
    if (!m_completed || !s_compositor)
        return;

    int layerValue = 2; // WlrLayer.Top default
    if (auto* attached = qobject_cast<WlrLayershellAttached*>(
            qmlAttachedPropertiesObject<WlrLayershell>(this, false))) {
        layerValue = attached->layer();
    }

    m_contentItem->setParentItem(s_compositor);
    m_contentItem->setZ(static_cast<qreal>(layerValue) * 10.0);

    connect(s_compositor, &QQuickItem::widthChanged, this, &PanelWindow::syncGeometry, Qt::UniqueConnection);
    connect(s_compositor, &QQuickItem::heightChanged, this, &PanelWindow::syncGeometry, Qt::UniqueConnection);
    syncGeometry();
}

void PanelWindow::syncGeometry() {
    QQuickItem* parentItem = m_contentItem->parentItem();
    if (!parentItem)
        return;

    const bool fullH = m_anchors->left() && m_anchors->right();
    const bool fullV = m_anchors->top() && m_anchors->bottom();

    if (fullH || (!m_anchors->left() && !m_anchors->right())) {
        m_contentItem->setX(0);
        m_contentItem->setWidth(parentItem->width());
    }
    if (fullV || (!m_anchors->top() && !m_anchors->bottom())) {
        m_contentItem->setY(0);
        m_contentItem->setHeight(parentItem->height());
    }
}

void PanelWindow::appendData(QQmlListProperty<QObject>* list, QObject* obj) {
    auto* self = static_cast<PanelWindow*>(list->object);
    if (!obj)
        return;
    self->m_data.append(obj);
    if (auto* item = qobject_cast<QQuickItem*>(obj)) {
        item->setParentItem(self->m_contentItem);
    } else {
        obj->setParent(self);
    }
}

qsizetype PanelWindow::countData(QQmlListProperty<QObject>* list) {
    return static_cast<PanelWindow*>(list->object)->m_data.size();
}

QObject* PanelWindow::atData(QQmlListProperty<QObject>* list, qsizetype index) {
    return static_cast<PanelWindow*>(list->object)->m_data.at(index);
}

void PanelWindow::clearData(QQmlListProperty<QObject>* list) {
    auto* self = static_cast<PanelWindow*>(list->object);
    self->m_data.clear();
}
