/*
 * Audacity: A Digital Audio Editor
 */
#pragma once

#include <memory>

#include <QObject>

#include "framework/global/iapplication.h"

namespace au::app {
//! NOTE MPC only: carries out the MPC's transport buttons, which mpc/mpc-exit-button.c sends as words
//! ("play", "play-start", "stop", "record") to the socket /tmp/mpc-cmd.
class MpcControls : public QObject
{
public:
    MpcControls(QObject* parent, const std::shared_ptr<muse::IApplication>& app);

private:
    void receive();
    void handle(const QByteArray& command);
    muse::modularity::ContextPtr activeContext() const;

    std::shared_ptr<muse::IApplication> m_app;
    int m_socket = -1;
};
}
