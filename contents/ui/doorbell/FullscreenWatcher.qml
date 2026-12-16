import QtQuick
import org.kde.taskmanager as TaskManager

// True while the active window is fullscreen (a game, a fullscreen video).
// Loaded through a Loader: without Plasma's task manager module it simply stays false.
Item {
    id: watcher
    visible: false

    property bool fullscreen: false

    function refresh() {
        var index = tasks.activeTask;
        fullscreen = index.valid === true
            && tasks.data(index, TaskManager.AbstractTasksModel.IsFullScreen) === true;
    }

    TaskManager.TasksModel {
        id: tasks
        groupMode: TaskManager.TasksModel.GroupDisabled
        filterByVirtualDesktop: false
        filterByActivity: false
        filterByScreen: false
        onActiveTaskChanged: watcher.refresh()
        onDataChanged: watcher.refresh()
        onCountChanged: watcher.refresh()
    }

    Component.onCompleted: refresh()
}
