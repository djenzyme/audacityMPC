/*
 * Audacity: A Digital Audio Editor
 */
#pragma once

#include <QObject>
#include <QPointer>
#include <QTimer>

class QFileDialog;
class QGuiApplication;

namespace au::app {
//! NOTE MPC only: tells the on-screen keyboard (mpc/mpc-touch.c) when a text field is being edited.
//! Shows it when a text field is tapped, or when a save dialog opens; hides it when the focus leaves.
//! Also keeps file dialogs on the drive Audacity is installed on.
class MpcTextFocus : public QObject
{
public:
    explicit MpcTextFocus(QGuiApplication* app);

protected:
    bool eventFilter(QObject* watched, QEvent* event) override;

private:
    void check();
    void prepare(QFileDialog* dialog);
    void send(const QByteArray& message);

    QTimer m_timer;
    QPointer<QObject> m_last;
    bool m_tapped = false;
    int m_socket = -1;
};
}
