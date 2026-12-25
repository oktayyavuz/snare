pragma Singleton
import QtQuick
import snare

QtObject { function cagir(i) { return JSON.parse(Arka.cagir(JSON.stringify(i))) } }
