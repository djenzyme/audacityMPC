/*
 * Audacity: A Digital Audio Editor
 */
#include "mpctextfocus.h"

#include <QAbstractItemView>
#include <QCursor>
#include <QDir>
#include <QEvent>
#include <QFileDialog>
#include <QGuiApplication>
#include <QInputMethodQueryEvent>
#include <QLineEdit>
#include <QQuickItem>
#include <QQuickWindow>
#include <QUrl>
#include <QWidget>
#include <QWindow>

#include <sys/socket.h>
#include <sys/un.h>
#include <cstring>

using namespace au::app;

static constexpr int SETTLE_MS = 120; // the focus moves a little after the tap
static constexpr int TAP_MARGIN = 12;

MpcTextFocus::MpcTextFocus(QGuiApplication* app)
    : QObject(app)
{
    m_socket = ::socket(AF_UNIX, SOCK_DGRAM | SOCK_NONBLOCK | SOCK_CLOEXEC, 0);

    m_timer.setSingleShot(true);
    m_timer.setInterval(SETTLE_MS);
    connect(&m_timer, &QTimer::timeout, this, [this]() { check(); });
    connect(app, &QGuiApplication::focusObjectChanged, this, [this]() { m_timer.start(); });
    app->installEventFilter(this);
}

bool MpcTextFocus::eventFilter(QObject* watched, QEvent* event)
{
    if (event->type() == QEvent::MouseButtonRelease) {
        m_tapped = true;
        m_timer.start();
    }
    if (event->type() == QEvent::Show) {
        if (auto dialog = qobject_cast<QFileDialog*>(watched)) {
            prepare(dialog);
        }
    }
    // Keys pressed in a file dialog belong to it. Otherwise the main window's shortcuts take some of them
    // (Enter would press the button selected there instead of saving).
    if (event->type() == QEvent::ShortcutOverride) {
        auto widget = qobject_cast<QWidget*>(watched);
        if (widget && qobject_cast<QFileDialog*>(widget->window())) {
            event->accept();
            return true;
        }
    }
    return QObject::eventFilter(watched, event);
}

//! Keeps a file dialog on the drive: everything above it is the system in RAM, gone after quitting.
void MpcTextFocus::prepare(QFileDialog* dialog)
{
    const QString drive = QDir::homePath();
    QList<QUrl> places { QUrl::fromLocalFile(drive) };
    const QString projects = drive + "/Audacity4/Projects";
    if (QDir(projects).exists()) {
        places << QUrl::fromLocalFile(projects);
    }
    dialog->setSidebarUrls(places);

    connect(dialog, &QFileDialog::directoryEntered, dialog, [dialog, drive](const QString& directory) {
        if (directory != drive && !directory.startsWith(drive + "/")) {
            dialog->setDirectory(drive);
        }
    });

    // no renaming by tapping a selected file again
    for (QAbstractItemView* view : dialog->findChildren<QAbstractItemView*>()) {
        view->setEditTriggers(QAbstractItemView::NoEditTriggers);
    }
}

void MpcTextFocus::check()
{
    const bool tapped = m_tapped;
    m_tapped = false;

    QObject* object = QGuiApplication::focusObject();
    const bool changed = object != m_last;
    m_last = object;

    // File lists also claim to take text (for renaming), so only real text widgets count
    bool isText = false;
    if (object && (!object->isWidgetType() || object->inherits("QLineEdit") || object->inherits("QAbstractSpinBox")
                   || object->inherits("QTextEdit") || object->inherits("QPlainTextEdit"))) {
        QInputMethodQueryEvent query(Qt::ImEnabled);
        QCoreApplication::sendEvent(object, &query);
        isText = query.value(Qt::ImEnabled).toBool();
    }
    if (!isText) {
        send("hide");
        return;
    }

    QRect field;
    qreal ratio = 1.0;
    bool saving = false;
    if (auto widget = qobject_cast<QWidget*>(object)) {
        field = QRect(widget->mapToGlobal(QPoint(0, 0)), widget->size());
        ratio = widget->devicePixelRatioF();
        auto dialog = qobject_cast<QFileDialog*>(widget->window());
        saving = dialog && dialog->acceptMode() == QFileDialog::AcceptSave;
        // fill in the suggested folder and name, selected so that typing replaces the name
        const QString suggested = qApp->property("mpcSaveAs").toString();
        auto name = qobject_cast<QLineEdit*>(widget);
        if (saving && name && name->text().isEmpty() && !suggested.isEmpty()) {
            qApp->setProperty("mpcSaveAs", QString());
            dialog->selectFile(suggested);
            name->selectAll();
        }
    } else if (auto item = qobject_cast<QQuickItem*>(object)) {
        field = QRectF(item->mapToGlobal(QPointF(0, 0)), item->size()).toRect();
        ratio = item->window() ? item->window()->devicePixelRatio() : 1.0;
    } else {
        return;
    }

    const bool inField = field.adjusted(-TAP_MARGIN, -TAP_MARGIN, TAP_MARGIN, TAP_MARGIN).contains(QCursor::pos());
    if (((tapped || changed) && inField) || (changed && saving)) {
        send("show " + QByteArray::number(qRound(field.top() * ratio)) + " "
             + QByteArray::number(qRound((field.top() + field.height()) * ratio)));
    }
}

void MpcTextFocus::send(const QByteArray& message)
{
    sockaddr_un address {};
    address.sun_family = AF_UNIX;
    std::strcpy(address.sun_path, "/tmp/mpc-text");
    ::sendto(m_socket, message.constData(), message.size(), MSG_NOSIGNAL, reinterpret_cast<sockaddr*>(&address), sizeof(address));
}
