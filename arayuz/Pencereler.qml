import QtQuick
import org.kde.taskmanager as TM

// Ekrandaki pencerelerin yerleri, en üstteki önce.
Item {
    id: kok
    visible: false
    function liste(ekran) {
        const l = []
        for (let i = 0; i < tekrar.count; i++) {
            const m = tekrar.itemAt(i)?.model, g = m?.Geometry
            if (!m?.IsWindow || m.IsMinimized || !(g?.width > 0)) continue
            const x = Math.max(0, g.x - ekran.x), y = Math.max(0, g.y - ekran.y), X = Math.min(ekran.width, g.x + g.width - ekran.x), Y = Math.min(ekran.height, g.y + g.height - ekran.y)
            if (X - x > 8 && Y - y > 8) l.push({ x: x, y: y, w: X - x, h: Y - y, sira: Number(m.StackingOrder) || 0 })
        }
        return l.sort((a, b) => b.sira - a.sira)
    }
    TM.VirtualDesktopInfo { id: masaustu }
    TM.ActivityInfo { id: etkinlik }
    TM.TasksModel { id: gorevler; groupMode: TM.TasksModel.GroupDisabled; filterByVirtualDesktop: true; virtualDesktop: masaustu.currentDesktop; filterByActivity: true; activity: etkinlik.currentActivity }
    Repeater { id: tekrar; model: gorevler; Item { required property var model } }
}
