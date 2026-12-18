/*
 * Audacity: A Digital Audio Editor
 */
#include "mpccontrols.h"

#include <QGuiApplication>
#include <QSocketNotifier>
#include <QTimer>
#include <QWindow>

#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include <cstring>

#include "framework/actions/iactionsdispatcher.h"
#include "framework/global/modularity/ioc.h"
#include "framework/ui/imainwindow.h"
#include "playback/iplaybackcontroller.h"
#include "record/irecordcontroller.h"

#include "log.h"

using namespace au::app;
using namespace muse;
using namespace muse::actions;

static const char* SOCKET_PATH = "/tmp/mpc-cmd";
static constexpr int STEP_MS = 150; // stopping takes effect a moment later

static void dispatch(const modularity::ContextPtr& ctx, const char* query)
{
    if (auto dispatcher = modularity::ioc(ctx)->resolve<IActionsDispatcher>("app")) {
        dispatcher->dispatch(ActionQuery(query));
    }
}

MpcControls::MpcControls(QObject* parent, const std::shared_ptr<IApplication>& app)
    : QObject(parent), m_app(app)
{
    ::unlink(SOCKET_PATH);
    m_socket = ::socket(AF_UNIX, SOCK_DGRAM | SOCK_NONBLOCK | SOCK_CLOEXEC, 0);
    sockaddr_un address {};
    address.sun_family = AF_UNIX;
    std::strcpy(address.sun_path, SOCKET_PATH);
    if (m_socket < 0 || ::bind(m_socket, reinterpret_cast<sockaddr*>(&address), sizeof(address)) != 0) {
        LOGE() << "MPC buttons not available";
        return;
    }
    auto notifier = new QSocketNotifier(m_socket, QSocketNotifier::Read, this);
    connect(notifier, &QSocketNotifier::activated, this, [this]() { receive(); });
}

void MpcControls::receive()
{
    char buffer[64];
    ssize_t size = 0;
    while ((size = ::recv(m_socket, buffer, sizeof(buffer), 0)) > 0) {
        handle(QByteArray(buffer, static_cast<int>(size)));
    }
}

//! Each open project has a window and a context of its own: take the one in front.
modularity::ContextPtr MpcControls::activeContext() const
{
    const std::vector<modularity::ContextPtr> contexts = m_app->contexts();
    QWindow* focused = QGuiApplication::focusWindow();
    for (const auto& ctx : contexts) {
        auto mainWindow = modularity::ioc(ctx)->resolve<ui::IMainWindow>("app");
        QWindow* window = mainWindow ? mainWindow->qWindow() : nullptr;
        if (window && focused && (window == focused || window->isAncestorOf(focused, QWindow::IncludeTransients))) {
            return ctx;
        }
    }
    return contexts.empty() ? nullptr : contexts.back();
}

void MpcControls::handle(const QByteArray& command)
{
    const modularity::ContextPtr ctx = activeContext();
    if (!ctx) {
        return;
    }
    LOGI() << "MPC button: " << command.toStdString();

    if (command == "stop") {
        auto player = modularity::ioc(ctx)->resolve<playback::IPlaybackController>("app");
        auto recorder = modularity::ioc(ctx)->resolve<record::IRecordController>("app");
        const bool idle = player && player->isStopped() && !(recorder && recorder->isRecording());
        // stops a recording, too; pressed again when nothing runs: back to the beginning
        dispatch(ctx, idle ? "action://playback/rewind-start" : "action://playback/stop");
        return;
    }

    // a dialog is waiting for an answer
    if (QGuiApplication::modalWindow()) {
        return;
    }

    if (command == "play") {
        dispatch(ctx, "action://playback/toggle-play-pause"); // pauses and resumes a recording, too
    } else if (command == "record") {
        dispatch(ctx, "action://record/start"); // again: stops
    } else if (command == "play-start") {
        // always from the beginning, as on the MPC
        auto recorder = modularity::ioc(ctx)->resolve<record::IRecordController>("app");
        if (recorder && recorder->isRecording()) {
            return;
        }
        dispatch(ctx, "action://playback/stop");
        QTimer::singleShot(STEP_MS, this, [ctx]() { dispatch(ctx, "action://playback/rewind-start"); });
        QTimer::singleShot(2 * STEP_MS, this, [ctx]() { dispatch(ctx, "action://playback/toggle-play-pause"); });
    }
}
