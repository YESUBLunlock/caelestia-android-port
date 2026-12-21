#pragma once

#include <QColor>
#include <QObject>
#include <QQmlListProperty>
#include <QQmlParserStatus>
#include <QQuickItem>
#include <QtQml/qqmlregistration.h>

class PanelAnchors : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool top READ top WRITE setTop NOTIFY changed)
    Q_PROPERTY(bool bottom READ bottom WRITE setBottom NOTIFY changed)
    Q_PROPERTY(bool left READ left WRITE setLeft NOTIFY changed)
    Q_PROPERTY(bool right READ right WRITE setRight NOTIFY changed)

public:
    explicit PanelAnchors(QObject* parent = nullptr) : QObject(parent) {}

    bool top() const { return m_top; }
    void setTop(bool v) { if (m_top != v) { m_top = v; emit changed(); } }

    bool bottom() const { return m_bottom; }
    void setBottom(bool v) { if (m_bottom != v) { m_bottom = v; emit changed(); } }

    bool left() const { return m_left; }
    void setLeft(bool v) { if (m_left != v) { m_left = v; emit changed(); } }

    bool right() const { return m_right; }
    void setRight(bool v) { if (m_right != v) { m_right = v; emit changed(); } }

signals:
    void changed();

private:
    bool m_top = false;
    bool m_bottom = false;
    bool m_left = false;
    bool m_right = false;
};

class PanelSurfaceFormat : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool opaque READ opaque WRITE setOpaque NOTIFY opaqueChanged)

public:
    explicit PanelSurfaceFormat(QObject* parent = nullptr) : QObject(parent) {}

    bool opaque() const { return m_opaque; }
    void setOpaque(bool v) { if (m_opaque != v) { m_opaque = v; emit opaqueChanged(); } }

signals:
    void opaqueChanged();

private:
    bool m_opaque = false;
};

class PanelWindow : public QObject, public QQmlParserStatus {
    Q_OBJECT
    Q_INTERFACES(QQmlParserStatus)
    QML_ELEMENT
    Q_CLASSINFO("DefaultProperty", "data")

    Q_PROPERTY(QObject* screen READ screen WRITE setScreen NOTIFY screenChanged)
    Q_PROPERTY(QColor color READ color WRITE setColor NOTIFY colorChanged)
    Q_PROPERTY(QObject* mask READ mask WRITE setMask NOTIFY maskChanged)
    Q_PROPERTY(bool visible READ visible WRITE setVisible NOTIFY visibleChanged)
    Q_PROPERTY(bool focusable READ focusable WRITE setFocusable NOTIFY focusableChanged)
    Q_PROPERTY(qreal width READ width WRITE setWidth NOTIFY widthChanged)
    Q_PROPERTY(qreal height READ height WRITE setHeight NOTIFY heightChanged)
    Q_PROPERTY(qreal implicitWidth READ implicitWidth WRITE setImplicitWidth NOTIFY implicitWidthChanged)
    Q_PROPERTY(qreal implicitHeight READ implicitHeight WRITE setImplicitHeight NOTIFY implicitHeightChanged)
    Q_PROPERTY(QQuickItem* contentItem READ contentItem CONSTANT)
    Q_PROPERTY(PanelAnchors* anchors READ anchors CONSTANT)
    Q_PROPERTY(PanelSurfaceFormat* surfaceFormat READ surfaceFormat CONSTANT)
    Q_PROPERTY(QQmlListProperty<QObject> data READ data)

public:
    explicit PanelWindow(QObject* parent = nullptr);
    ~PanelWindow() override;

    static void setCompositor(QQuickItem* compositor);

    QObject* screen() const { return m_screen; }
    void setScreen(QObject* screen);

    QColor color() const { return m_color; }
    void setColor(const QColor& color);

    QObject* mask() const { return m_mask; }
    void setMask(QObject* mask);

    bool visible() const;
    void setVisible(bool visible);

    bool focusable() const { return m_focusable; }
    void setFocusable(bool focusable);

    qreal width() const;
    void setWidth(qreal width);

    qreal height() const;
    void setHeight(qreal height);

    qreal implicitWidth() const;
    void setImplicitWidth(qreal width);

    qreal implicitHeight() const;
    void setImplicitHeight(qreal height);

    QQuickItem* contentItem() const { return m_contentItem; }
    PanelAnchors* anchors() const { return m_anchors; }
    PanelSurfaceFormat* surfaceFormat() const { return m_surfaceFormat; }
    QQmlListProperty<QObject> data();

    void classBegin() override {}
    void componentComplete() override;

signals:
    void screenChanged();
    void colorChanged();
    void maskChanged();
    void visibleChanged();
    void focusableChanged();
    void widthChanged();
    void heightChanged();
    void implicitWidthChanged();
    void implicitHeightChanged();

private:
    void attachToCompositor();
    void syncGeometry();

    static void appendData(QQmlListProperty<QObject>* list, QObject* obj);
    static qsizetype countData(QQmlListProperty<QObject>* list);
    static QObject* atData(QQmlListProperty<QObject>* list, qsizetype index);
    static void clearData(QQmlListProperty<QObject>* list);

    static QQuickItem* s_compositor;
    static QList<PanelWindow*> s_instances;

    QQuickItem* m_contentItem = nullptr;
    PanelAnchors* m_anchors = nullptr;
    PanelSurfaceFormat* m_surfaceFormat = nullptr;
    QObject* m_screen = nullptr;
    QObject* m_mask = nullptr;
    QColor m_color = Qt::transparent;
    bool m_focusable = false;
    bool m_completed = false;
    QList<QObject*> m_data;
};
